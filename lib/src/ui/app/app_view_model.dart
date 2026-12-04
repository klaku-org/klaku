// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:io';

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/autostart.dart';
import '../../data/services/window_platform.dart';
import '../../domain/note.dart';
import '../../domain/note_edge.dart';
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
    Future<void> Function()? quit,
    SettingsStore? settings,
    Autostart? autostart,
    Future<void> Function()? relaunch,
  })  : _quit = quit ?? (() async => exit(0)),
        settings = settings ?? SettingsStore.memory(),
        _autostart = autostart ?? Autostart.locate(),
        _relaunch = relaunch ?? quit ?? (() async => exit(0)) {
    _store.addListener(_closeVanished);
  }

  final NoteStore _store;
  final WindowPlatform _platform;
  final Future<void> Function() _quit;
  final Autostart _autostart;

  /// What the app is set to; every window draws by it.
  final SettingsStore settings;

  /// Ends this run and starts the app again, which reads its settings anew.
  final Future<void> Function() _relaunch;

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
    for (final note in _store.notes.reversed) {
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
    if (request.startsWith('open ')) return openFile(File(request.substring('open '.length)));
    showList();
  }

  /// Opens the note in [file]. A file that is not a note in the notes folder
  /// cannot be opened as one, and brings up the list instead.
  Future<void> openFile(File file) async {
    final id = await _store.noteIn(file);
    if (id != null) return openNote(id);
    stderr.writeln('klaku-notes: ${file.path} is not a note in ${notesFolder.path}');
    showList();
  }

  void showList() {
    final list = _list;
    if (list != null) {
      list.controller.activate();
      return;
    }
    _list = AppWindow(
      _platform.createListWindow(size: const Size(360, 520), title: 'Klaku Notes', delegate: _CloseHandler(closeList)),
      NotesListViewModel(store: _store),
    );
    notifyListeners();
  }

  /// Whether the list's and settings' windows have no frame, so they offer
  /// their own way to move, resize and close them.
  bool get panelsAreFrameless => _platform.frameless;

  /// Hands [window] to the window manager to be dragged.
  void beginMove(RegularWindowController window) => _platform.beginMove(window);

  /// Hands [window] to the window manager to be resized from [edge].
  void beginResize(RegularWindowController window, NoteEdge edge) => _platform.beginResize(window, edge);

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
      open.controller.activate();
      return;
    }
    _settingsWindow = AppWindow(
      _platform.createSettingsWindow(
        size: const Size(420, 540),
        title: 'Klaku Notes Settings',
        delegate: _CloseHandler(closeSettings),
      ),
      SettingsViewModel(
        settings: settings,
        autostart: _autostart,
        notesFolder: notesFolder,
        changeNotesFolder: changeNotesFolder,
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
  Directory get notesFolder => _store.folder;

  /// Keeps the notes in [dir] from now on. The app writes everything, then
  /// starts again over the notes there; notes already written stay in the
  /// folder they are in. Throws a [FileSystemException] if [dir] cannot be
  /// made, and changes nothing.
  Future<void> changeNotesFolder(Directory dir) async {
    if (dir.absolute.path == notesFolder.absolute.path) return;
    await dir.create(recursive: true);
    await settings.setNotesDir(dir.absolute.path);
    await _store.flush();
    await _relaunch();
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
      existing.controller.activate();
      return;
    }
    final window = _platform.createNoteWindow(
      size: note.size,
      title: note.title,
      delegate: _CloseHandler(() => closeNote(note.id)),
    );
    if (note.position case final position?) _platform.moveTo(window, position);
    window.addListener(() => _remember(note.id, window));
    _store.setOpen(note.id, open: true);
    _notes[note.id] = AppWindow(
      window,
      NoteViewModel(book: _store, id: note.id, host: WindowNoteHost(window, _platform), autofocus: autofocus),
    );
    notifyListeners();
  }

  /// Keeps the note's size and place as the window manager reports them.
  void _remember(String id, RegularWindowController window) {
    if (!_notes.containsKey(id)) return;
    _store.setFrame(id, size: window.contentSize, position: _platform.positionOf(window));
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
    _quitIfDone();
  }

  /// A note deleted outside the app takes its window with it.
  void _closeVanished() {
    final gone = [for (final id in _notes.keys) if (_store[id] == null) id];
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
  AppWindow(this.controller, this.viewModel);

  final RegularWindowController controller;
  final T viewModel;

  void dispose() {
    controller.destroy();
    viewModel.dispose();
  }
}

/// Routes the window manager's close (Alt+F4, the dock) through the same path
/// as the note's own close button.
class _CloseHandler with RegularWindowControllerDelegate {
  _CloseHandler(this.onClose);

  final VoidCallback onClose;

  @override
  void onWindowCloseRequested(RegularWindowController controller) => onClose();
}
