import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/autostart.dart';
import '../../data/services/note_files.dart';
import '../../domain/note.dart';
import '../note/note_view_model.dart';
import '../notes_list/notes_list_view_model.dart';
import '../settings/settings_view_model.dart';
import 'window_note_host.dart';

/// The desktop app's windows: the notes list, the settings, and one window per
/// open note.
///
/// A note is in the notes folder, or in any other folder a file is opened
/// from, as Files opens one: that folder's notes are read when it is, and
/// let go with its last window. An already open note is raised rather than
/// opened twice, because two windows on one note is how edits get lost.
/// Closing the list leaves notes open; the app exits when its last window
/// closes.
class NotesAppViewModel extends ChangeNotifier {
  NotesAppViewModel({
    required this._store,
    required this._platform,
    required this._quit,
    SettingsStore? settings,
    this._autostart,
    this._relaunch,
    this._folderOf,
    void Function(String message)? warn,
  }) : settings = settings ?? SettingsStore.memory(),
       _warn = warn ?? debugPrint {
    _store.addListener(_closeVanished);
  }

  final NoteStore _store;
  final WindowPlatform _platform;
  final Future<void> Function() _quit;

  /// The login entry, where supported (not in the web demo).
  final Autostart? _autostart;

  /// Reports what the app couldn't do to whoever started it.
  final void Function(String message) _warn;

  /// The app's settings, which every window draws with.
  final SettingsStore settings;

  /// Exits and restarts the app, which then re-reads its settings. When null,
  /// as in the web demo, the notes stay where they are.
  final Future<void> Function()? _relaunch;

  /// The notes in the folder of the file at a path, for a note opened from
  /// outside the notes folder. When null, only the notes folder's open.
  final NoteFiles Function(String path)? _folderOf;

  /// The notes of other folders with a note open, by folder.
  final Map<String, NoteStore> _folders = {};

  /// The store of each open note, the notes folder's or another's.
  final Map<String, NoteStore> _storeOf = {};

  AppWindow<NotesListViewModel>? _list;
  AppWindow<SettingsViewModel>? _settingsWindow;
  final Map<String, AppWindow<NoteViewModel>> _notes = {};

  /// The notes list window, while it's open.
  AppWindow<NotesListViewModel>? get list => _list;

  /// The settings window, while it's open.
  AppWindow<SettingsViewModel>? get settingsWindow => _settingsWindow;

  /// The windows of all open notes.
  Iterable<AppWindow<NoteViewModel>> get notes => _notes.values;

  /// Reopens the notes that were open when the app last ran, then handles the
  /// launch's requests. With no requests, as at login, the app shows only the
  /// notes left open; if there are none, it exits.
  void start([List<String> requests = const ['show']]) {
    for (final note in _store.notes) {
      if (note.open) _openWindow(_store, note);
    }
    requests.forEach(handle);
    if (requests.isEmpty) _quitIfDone();
  }

  /// Handles a launch request, from this launch or forwarded from a later one:
  /// `new` creates a note, `open <path>` opens the note in that file, and
  /// anything else shows the list, which is how the user finds the app again.
  Future<void> handle(String request) async {
    if (request == 'new') return newNote();
    if (request.startsWith('open ')) return openPath(request.substring('open '.length));
    showList();
  }

  /// Opens the note in the file at [path], in the notes folder or any other. A
  /// file that isn't a note can't be opened, and shows the list instead.
  Future<void> openPath(String path) async {
    if (await _store.noteAt(path) case final id?) return openNote(id);
    final store = await _storeAt(path);
    if (await store?.noteAt(path) case final id?) return _openWindow(store!, store[id]!);
    _warn('klaku-notes: $path is not a note');
    showList();
  }

  /// The notes of the folder [path] is in, read the first time one of them is
  /// opened and followed from then on. Null where only the notes folder opens.
  Future<NoteStore?> _storeAt(String path) async {
    final folderOf = _folderOf;
    if (folderOf == null) return null;
    final files = folderOf(path);
    if (_folders[files.folder] case final open?) return open;
    final store = await NoteStore.open(files);
    // Opened twice at once: the first stands.
    if (_folders[files.folder] case final first?) {
      store.dispose();
      return first;
    }
    return _folders[files.folder] = store
      ..watchFolder()
      ..addListener(_closeVanished);
  }

  /// Lets go of [store], another folder's, once none of its notes is open.
  Future<void> _releaseIfDone(NoteStore store) async {
    if (identical(store, _store) || _storeOf.values.any((s) => identical(s, store))) return;
    _folders.remove(store.folder);
    store.removeListener(_closeVanished);
    await store.flush();
    store.dispose();
  }

  void showList() {
    final list = _list;
    if (list != null) {
      list.window.activate();
      return;
    }
    _list = AppWindow(
      _platform.createWindow(
        role: WindowRole.main,
        size: const Size(360, 520),
        title: 'Klaku Notes',
        onCloseRequested: closeList,
      ),
      NotesListViewModel(store: _store),
    );
    notifyListeners();
  }

  /// Whether the list and settings windows are frameless, so they must provide
  /// their own ways to move, resize and close.
  bool get panelsAreFrameless => _platform.frameless;

  /// Shows [windows] the platform's way: separate desktop windows, or windows
  /// on a simulated desktop in the web demo.
  Widget present(List<PresentedWindow> windows) => _platform.present(windows);

  void closeList() {
    final list = _list;
    if (list == null) return;
    _list = null;
    notifyListeners();
    list.dispose();
    _quitIfDone();
  }

  /// Shows the settings, raising the window if it's already open.
  void showSettings() {
    if (_settingsWindow case final open?) {
      open.window.activate();
      return;
    }
    _settingsWindow = AppWindow(
      _platform.createWindow(
        role: WindowRole.utility,
        size: const Size(420, 540),
        title: 'Klaku Notes Settings',
        onCloseRequested: closeSettings,
      ),
      SettingsViewModel(
        settings: settings,
        autostart: _autostart,
        notesFolder: notesFolder,
        changeNotesFolder: _relaunch != null ? changeNotesFolder : null,
      ),
    );
    notifyListeners();
  }

  void closeSettings() {
    final window = _settingsWindow;
    if (window == null) return;
    _settingsWindow = null;
    notifyListeners();
    window.dispose();
    _quitIfDone();
  }

  String get notesFolder => _store.folder;

  /// Stores notes in the folder at [path] from now on. The app writes
  /// everything pending, then restarts over the notes there; existing notes
  /// stay in their current folder. Throws a [NoteFilesException] if the folder
  /// can't be created, and changes nothing.
  Future<void> changeNotesFolder(String path) async {
    final relaunch = _relaunch;
    if (relaunch == null) return;
    final folder = await _store.makeFolder(path);
    if (folder == notesFolder) return;
    await settings.setNotesDir(folder);
    await _store.flush();
    await relaunch();
  }

  /// Creates a new note, in the notes folder, in the default color from
  /// settings.
  void newNote() => _openWindow(_store, _store.create(color: settings.settings.defaultColor), autofocus: true);

  /// Opens note [id] of the notes folder.
  void openNote(String id) {
    final note = _store[id];
    if (note != null) _openWindow(_store, note);
  }

  void _openWindow(NoteStore store, Note note, {bool autofocus = false}) {
    final existing = _notes[note.id];
    if (existing != null) {
      existing.window.activate();
      return;
    }
    final window = _platform.createWindow(
      role: WindowRole.document,
      size: note.size,
      title: note.title,
      onCloseRequested: () => closeNote(note.id),
    );
    if (note.position case final position?) window.moveTo(position);
    window.addListener(() => _remember(note.id, window));
    store.setOpen(note.id, open: true);
    _storeOf[note.id] = store;
    _notes[note.id] = AppWindow(
      window,
      NoteViewModel(
        book: store,
        id: note.id,
        host: WindowNoteHost(window, frameless: _platform.frameless),
        autofocus: autofocus,
      ),
    );
    notifyListeners();
  }

  /// Saves the note's size and position as reported by the window manager.
  void _remember(String id, PlatformWindow window) {
    if (!_notes.containsKey(id)) return;
    _storeOf[id]?.setFrame(id, size: window.contentSize, position: window.position);
  }

  /// Closes a note. An empty note isn't kept: closing it is the same as never
  /// having written it.
  void closeNote(String id) {
    final window = _notes.remove(id);
    final store = _storeOf.remove(id);
    if (window == null || store == null) return;
    notifyListeners();
    window.dispose();
    if (store[id]?.isEmpty ?? false) {
      store.delete(id);
    } else {
      store.setOpen(id, open: false);
    }
    _releaseIfDone(store);
    _quitIfDone();
  }

  Future<void> deleteNote(String id) async {
    final window = _notes.remove(id);
    final store = _storeOf.remove(id) ?? _store;
    if (window != null) {
      notifyListeners();
      window.dispose();
    }
    await store.delete(id);
    await _releaseIfDone(store);
    await _quitIfDone();
  }

  /// Closes the windows of notes deleted outside the app.
  void _closeVanished() {
    final gone = [
      for (final MapEntry(key: id, value: store) in _storeOf.entries)
        if (store[id] == null) id,
    ];
    if (gone.isEmpty) return;
    final windows = [for (final id in gone) _notes.remove(id)!];
    final stores = {for (final id in gone) _storeOf.remove(id)!};
    notifyListeners();
    for (final window in windows) {
      window.dispose();
    }
    stores.forEach(_releaseIfDone);
    _quitIfDone();
  }

  Future<void> _quitIfDone() async {
    if (_list != null || _settingsWindow != null || _notes.isNotEmpty) return;
    await Future.wait([_store.flush(), for (final store in _folders.values) store.flush()]);
    await _quit();
  }
}

/// A window and the view model of its content, which are created and destroyed
/// together.
class AppWindow<T extends ChangeNotifier> {
  AppWindow(this.window, this.viewModel);

  final PlatformWindow window;
  final T viewModel;

  void dispose() {
    window.destroy();
    viewModel.dispose();
  }
}
