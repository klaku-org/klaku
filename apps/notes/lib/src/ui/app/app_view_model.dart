import 'package:flutter/widgets.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/autostart.dart';
import '../../data/services/window_platform.dart';
import '../../domain/note.dart';
import '../note/note_view_model.dart';
import '../notes_list/notes_list_view_model.dart';
import '../settings/settings_view_model.dart';
import 'window_note_host.dart';

/// The desktop app's windows: the notes list, the settings, and one window
/// per open note.
///
/// A note that is already open is raised rather than opened twice, because
/// two windows onto one note is how a sentence gets lost. Closing the list
/// leaves the notes where they are; the app ends when its last window does.
class NotesAppViewModel extends ChangeNotifier {
  NotesAppViewModel({
    required this._store,
    required this._platform,
    required this._quit,
    SettingsStore? settings,
    this._autostart,
    this._relaunch,
    void Function(String message)? warn,
  }) : settings = settings ?? SettingsStore.memory(),
       _warn = warn ?? debugPrint {
    _store.addListener(_closeVanished);
  }

  final NoteStore _store;
  final WindowPlatform _platform;
  final Future<void> Function() _quit;

  /// The login entry, where there is one: not in the web demo.
  final Autostart? _autostart;

  /// Tells whoever started the app what it could not do.
  final void Function(String message) _warn;

  /// What the app is set to; every window draws by it.
  final SettingsStore settings;

  /// Ends this run and starts the app again, which reads its settings anew;
  /// without one, as in the web demo, the notes stay where they are.
  final Future<void> Function()? _relaunch;

  AppWindow<NotesListViewModel>? _list;
  AppWindow<SettingsViewModel>? _settingsWindow;
  final Map<String, AppWindow<NoteViewModel>> _notes = {};

  /// The notes list's window, while it is open.
  AppWindow<NotesListViewModel>? get list => _list;

  /// The settings window, while it is open.
  AppWindow<SettingsViewModel>? get settingsWindow => _settingsWindow;

  /// Every open note's window.
  Iterable<AppWindow<NoteViewModel>> get notes => _notes.values;

  /// Reopens the notes that were open when the app last ran, then does what
  /// the launch asked for. Asked for nothing, as at login, the app is only
  /// the notes left open; with none, there is nothing to show, and it ends.
  void start([List<String> requests = const ['show']]) {
    for (final note in _store.notes) {
      if (note.open) _openWindow(note);
    }
    requests.forEach(handle);
    if (requests.isEmpty) _quitIfDone();
  }

  /// What a launch asked for, this one's or a later one's handed over: `new`
  /// for a new note, `open <path>` for the note in that file; anything else
  /// brings up the list, which is how the app is found again.
  Future<void> handle(String request) async {
    if (request == 'new') return newNote();
    if (request.startsWith('open ')) return openPath(request.substring('open '.length));
    showList();
  }

  /// Opens the note in the file at [path]. A file that is not a note in the
  /// notes folder cannot be opened as one, and brings up the list instead.
  Future<void> openPath(String path) async {
    final id = await _store.noteAt(path);
    if (id != null) return openNote(id);
    _warn('klaku-notes: $path is not a note in $notesFolder');
    showList();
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

  /// Whether the list's and settings' windows have no frame, so they offer
  /// their own way to move, resize and close them.
  bool get panelsAreFrameless => _platform.frameless;

  /// Shows [windows] as the platform does: each a window of its own on the
  /// desktop, on a desk in the web demo.
  Widget present(List<PresentedWindow> windows) => _platform.present(windows);

  void closeList() {
    final list = _list;
    if (list == null) return;
    _list = null;
    notifyListeners();
    list.dispose();
    _quitIfDone();
  }

  /// Brings up the settings, raising the window if it is open already.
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

  /// The folder the notes are in.
  String get notesFolder => _store.folder;

  /// Keeps the notes in the folder at [path] from now on. The app writes
  /// everything, then starts again over the notes there; notes already
  /// written stay in the folder they are in. Throws a [NoteFilesException]
  /// if the folder cannot be made, and changes nothing.
  Future<void> changeNotesFolder(String path) async {
    final relaunch = _relaunch;
    if (relaunch == null) return;
    final folder = await _store.makeFolder(path);
    if (folder == notesFolder) return;
    await settings.setNotesDir(folder);
    await _store.flush();
    await relaunch();
  }

  /// A new note, in the colour the settings give new notes.
  void newNote() => _openWindow(_store.create(color: settings.settings.defaultColor), autofocus: true);

  void openNote(String id) {
    final note = _store[id];
    if (note != null) _openWindow(note);
  }

  void _openWindow(Note note, {bool autofocus = false}) {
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
    _store.setOpen(note.id, open: true);
    _notes[note.id] = AppWindow(
      window,
      NoteViewModel(
        book: _store,
        id: note.id,
        host: WindowNoteHost(window, frameless: _platform.frameless),
        autofocus: autofocus,
      ),
    );
    notifyListeners();
  }

  /// Keeps the note's size and place as the window manager reports them.
  void _remember(String id, PlatformWindow window) {
    if (!_notes.containsKey(id)) return;
    _store.setFrame(id, size: window.contentSize, position: window.position);
  }

  /// Puts the note away. An empty note is not kept: closing it is the same
  /// as never having written it.
  void closeNote(String id) {
    final window = _notes.remove(id);
    if (window == null) return;
    notifyListeners();
    window.dispose();
    if (_store[id]?.isEmpty ?? false) {
      _store.delete(id);
    } else {
      _store.setOpen(id, open: false);
    }
    _quitIfDone();
  }

  Future<void> deleteNote(String id) async {
    final window = _notes.remove(id);
    if (window != null) {
      notifyListeners();
      window.dispose();
    }
    await _store.delete(id);
    await _quitIfDone();
  }

  /// A note deleted outside the app takes its window with it.
  void _closeVanished() {
    final gone = [
      for (final id in _notes.keys)
        if (_store[id] == null) id,
    ];
    if (gone.isEmpty) return;
    final windows = [for (final id in gone) _notes.remove(id)!];
    notifyListeners();
    for (final window in windows) {
      window.dispose();
    }
    _quitIfDone();
  }

  Future<void> _quitIfDone() async {
    if (_list != null || _settingsWindow != null || _notes.isNotEmpty) return;
    await _store.flush();
    await _quit();
  }
}

/// A window and the view model of what it shows, which live and go together.
class AppWindow<T extends ChangeNotifier> {
  AppWindow(this.window, this.viewModel);

  final PlatformWindow window;
  final T viewModel;

  void dispose() {
    window.destroy();
    viewModel.dispose();
  }
}
