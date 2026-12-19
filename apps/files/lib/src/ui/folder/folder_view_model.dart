import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:klaku_notes/notes.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/repositories/folder_store.dart';
import '../../data/services/environment.dart';
import '../../data/services/folder_files.dart';
import '../../data/services/trash.dart';
import '../../domain/entry.dart';
import '../../domain/place.dart';
import '../../domain/settings.dart';
import 'entries.dart';
import 'folder_state.dart';

/// A message for the user, shown as a toast: something done that can be undone,
/// or something that failed.
@immutable
class FilesNotice {
  const FilesNotice(this.message, {this.action, this.onAction});

  final String message;

  /// The action's label, in lowercase, e.g. `undo`.
  final String? action;
  final VoidCallback? onAction;
}

/// Files' logic over one folder at a time: which folder is open and how it's
/// shown, the back/forward history, and operations on its contents. Opens at
/// the home folder.
class FolderViewModel extends ChangeNotifier {
  FolderViewModel(this.environment)
    : store = FolderStore(files: environment.files, home: environment.home, named: {environment.trash.files: 'Trash'}) {
    store.addListener(notifyListeners);
  }

  final FilesEnvironment environment;
  final FolderStore store;

  final _notices = StreamController<FilesNotice>.broadcast();
  final _back = <String>[];
  final _forward = <String>[];
  var _places = const <Place>[];
  var _settings = const FilesSettings();
  var _look = FolderLook.list;
  var _sortBy = EntrySort.name;
  var _ascending = true;
  var _query = '';

  /// The open folder's notes, opened when one of them is first edited.
  NoteFolder? _notes;
  OpenNote? _editing;

  /// The tile [_editing] is drawn in: its file's name, kept through a rename
  /// until the folder, read again, has the new name, so the note moves from
  /// one tile to the other in one step.
  String? _editingName;

  /// Whether [_editing] is drawn in its tile, rather than over the folder by
  /// the page.
  var _inTile = true;

  /// Messages for the user, as they occur.
  Stream<FilesNotice> get notices => _notices.stream;

  /// The sidebar places.
  List<Place> get places => _places;

  /// Whether there's a folder to go back to.
  bool get canGoBack => _back.isNotEmpty;

  /// Whether there's a folder to go forward to.
  bool get canGoForward => _forward.isNotEmpty;

  /// The note being edited in its tile, or null.
  OpenNote? get editing => _editing;

  /// How the folder is shown: as tiles, or a list.
  FolderLook get look => _look;

  /// The open folder as the views draw it: the search results, in the chosen
  /// sort order, folders first.
  FolderState get state {
    final query = _query.toLowerCase();
    final editing = _editingTile();
    final shown = [
      for (final entry in store.entries)
        if (query.isEmpty || _words(entry).any((w) => w.toLowerCase().contains(query))) entry,
    ]..sort(_compare);
    // A note with no file yet is still in its tile, last.
    if (editing == FolderState.unwritten) shown.add(TextEntry(name: editing!, excerpt: ''));
    return FolderState(
      name: store.name,
      trail: store.trail,
      entries: shown,
      total: store.entries.length,
      look: _look,
      layoutOf: (columns) => store.layoutFor(columns, [for (final e in shown) (e.name, FolderState.sizeOf(e))]),
      loading: store.loading,
      query: _query,
      sortBy: _sortBy,
      ascending: _ascending,
      editing: editing,
    );
  }

  static Iterable<String> _words(Entry entry) => [
    entry.name,
    if (entry is AppEntry) entry.label,
    if (entry case TextEntry(:final title?)) title,
  ];

  int _compare(Entry a, Entry b) {
    // Folders first, whichever way: they are where to go, not what to open.
    final folders = (b is FolderEntry ? 1 : 0) - (a is FolderEntry ? 1 : 0);
    if (folders != 0) return folders;
    final order = switch (_sortBy) {
      EntrySort.name => _byName(a, b),
      EntrySort.kind => a.kind.compareTo(b.kind) != 0 ? a.kind.compareTo(b.kind) : _byName(a, b),
      EntrySort.modified => (a.modified ?? DateTime(0)).compareTo(b.modified ?? DateTime(0)),
    };
    return _ascending ? order : -order;
  }

  static int _byName(Entry a, Entry b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());

  /// Reads the settings and places, and opens the home folder.
  Future<void> start() => startAt(environment.home);

  /// Reads the settings and places, and opens the folder at [path], for a
  /// phone's single-folder page.
  Future<void> startAt(String path) async {
    _settings = await environment.settings.read();
    _look = _settings.tiles ? FolderLook.tiles : FolderLook.list;
    await Future.wait([store.open(path), _readPlaces()]);
  }

  /// Reads the sidebar places: the home's standard folders and the trash, then
  /// the user's added folders, then devices.
  Future<void> _readPlaces() async {
    final fs = environment.files.fs;
    final read = await environment.places.read();
    _places = [
      ...read.where((p) => !p.isDevice),
      for (final path in _settings.kept)
        if (await fs.isDirectory(path)) Place(name: fs.path.basename(path), path: path, kind: PlaceKind.folder),
      ...read.where((p) => p.isDevice),
    ];
    notifyListeners();
  }

  /// Ejects the device [place]. If a folder on it is open, opens home first, so
  /// nothing on it is in use.
  Future<void> eject(Place place) async {
    final p = environment.files.fs.path;
    if (store.path case final here? when p.equals(here, place.path) || p.isWithin(place.path, here)) {
      await go(environment.home);
    }
    try {
      await environment.ejector.eject(place.path);
      _tell(FilesNotice('${place.name} can be taken out'));
    } on Exception catch (e) {
      _tell(FilesNotice('Could not eject ${place.name}: $e'));
    }
    await _readPlaces();
  }

  /// Whether the folder at [path] is in the sidebar.
  bool isKept(String path) => _settings.kept.contains(path);

  /// Adds the folder [entry], in the open folder, to the sidebar.
  Future<void> keep(Entry entry) async {
    final path = store.pathOf(entry.name);
    if (entry is! FolderEntry || isKept(path)) return;
    await _saveSettings(_settings.copyWith(kept: [..._settings.kept, path]));
    await _readPlaces();
  }

  /// Removes [place] from the sidebar. The folder itself isn't touched.
  Future<void> unkeep(Place place) async {
    await _saveSettings(
      _settings.copyWith(
        kept: [
          for (final p in _settings.kept)
            if (p != place.path) p,
        ],
      ),
    );
    await _readPlaces();
  }

  Future<void> _saveSettings(FilesSettings settings) async {
    _settings = settings;
    try {
      await environment.settings.write(settings);
    } on Exception catch (e) {
      _tell(FilesNotice('Could not keep the settings: $e'));
    }
  }

  /// Opens the folder at [path], pushing the current one onto the back history.
  Future<void> go(String path) async {
    if (store.path case final from? when from != path) {
      _back.add(from);
      // Somewhere new: what was gone back from is no longer ahead, as in a
      // browser.
      _forward.clear();
    }
    _query = '';
    if (store.path != path) await _closeNotes();
    await store.open(path);
  }

  /// Goes back to the previously open folder.
  Future<void> back() async {
    if (_back.isEmpty) return;
    if (store.path case final here?) _forward.add(here);
    _query = '';
    await _closeNotes();
    await store.open(_back.removeLast());
  }

  /// Goes forward to the folder last gone back from.
  Future<void> forward() async {
    if (_forward.isEmpty) return;
    if (store.path case final here?) _back.add(here);
    _query = '';
    await _closeNotes();
    await store.open(_forward.removeLast());
  }

  /// Opens the parent folder, the last step of the trail.
  Future<void> up() async {
    if (store.trail.lastOrNull case final parent?) await go(parent.path);
  }

  /// Opens [entry]: a folder in place, anything else in the app that handles
  /// it.
  Future<void> open(Entry entry) async {
    final path = store.pathOf(entry.name);
    if (entry is FolderEntry) return go(path);
    try {
      await environment.opener.open(path);
    } on Exception catch (e) {
      _tell(FilesNotice('Could not open ${entry.name}: $e'));
    }
  }

  /// Opens the note [entry] to be edited, closing any other: in its tile, or
  /// with [inTile] false for the page to show it over the folder, as on a
  /// phone. Anything that isn't a note is opened as [open] opens it.
  Future<void> edit(Entry entry, {bool inTile = true}) async {
    final here = store.path;
    if (entry is! TextEntry || here == null) return open(entry);
    final notes = await _notesHere(here);
    final note = await notes.note(store.pathOf(entry.name), onClose: stopEditing);
    // Not a note to Notes, or another folder opened in the meantime.
    if (note == null || store.path != here) {
      note?.dispose();
      return open(entry);
    }
    _startEditing(note, name: entry.name, inTile: inTile);
  }

  /// Starts a new note here, to be edited as [edit] edits one. It is written to
  /// a file once it has text; until then, in a tile, it has one of its own
  /// ([FolderState.unwritten]).
  Future<void> newNote({bool inTile = true}) async {
    final here = store.path;
    if (here == null) return;
    final notes = await _notesHere(here);
    if (store.path != here) return;
    _startEditing(notes.create(onClose: stopEditing), inTile: inTile);
  }

  /// The open folder's notes, opened the first time one is edited.
  Future<NoteFolder> _notesHere(String folder) async =>
      _notes?.folder == folder ? _notes! : _notes = await _reopenNotes(folder);

  void _startEditing(OpenNote note, {required bool inTile, String? name}) {
    _dropEditing();
    _editing = note..addListener(_noteMoved);
    _editingName = name;
    _inTile = inTile;
    notifyListeners();
  }

  /// Closes the note being edited, back to its tile, which is read again for
  /// what was written.
  void stopEditing() {
    if (_editing == null) return;
    _dropEditing();
    notifyListeners();
    unawaited(store.reload());
  }

  /// The edited note's file was written for the first time, renamed for its
  /// title, or deleted: the folder is read again at once, not only when its
  /// watch reports it, which a folder in memory never does.
  void _noteMoved() {
    notifyListeners();
    unawaited(store.reload());
  }

  void _dropEditing() {
    _editing
      ?..removeListener(_noteMoved)
      ..dispose();
    _editing = null;
    _editingName = null;
  }

  /// The notes in [folder], those of the folder open before closed first.
  Future<NoteFolder> _reopenNotes(String folder) async {
    await _closeNotes();
    return NoteFolder.open(environment.files.fs, folder);
  }

  /// Stops editing, and writes and closes the open folder's notes: as another
  /// folder opens, or the app closes.
  Future<void> _closeNotes() async {
    _dropEditing();
    final notes = _notes;
    _notes = null;
    await notes?.close();
  }

  /// The tile the note being edited is drawn in, if it is edited in one: its
  /// file's name once the folder has it, which it doesn't for a moment after a
  /// rename; or, with no file the folder lists, as for a new note or one
  /// emptied, [FolderState.unwritten].
  String? _editingTile() {
    final note = _editing;
    if (note == null || !_inTile) return null;
    final names = {for (final e in store.entries) e.name};
    if (note.path case final path?) {
      final name = environment.files.fs.path.basename(path);
      if (names.contains(name)) _editingName = name;
    }
    return names.contains(_editingName) ? _editingName : FolderState.unwritten;
  }

  /// Saves the tile arrangement at the board's width.
  Future<void> arrange(KTileLayout layout) => store.arrange(layout);

  /// Resizes [name]'s tile to [size], moving other tiles out of the way.
  Future<void> resize(String name, KTileSize size) =>
      store.resize(name, size, [for (final e in state.entries) (e.name, FolderState.sizeOf(e))]);

  /// Sets [name]'s tile color to [swatch], or back to its default when null.
  Future<void> recolour(String name, KSwatchName? swatch) => store.recolour(name, swatch);

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  void showAs(FolderLook look) {
    _look = look;
    notifyListeners();
    _saveSettings(_settings.copyWith(tiles: look == FolderLook.tiles));
  }

  void sort(EntrySort by, bool ascending) {
    _sortBy = by;
    _ascending = ascending;
    notifyListeners();
  }

  /// Creates a folder here named [name], or the next free name.
  Future<void> newFolder(String name) => _try(() => store.newFolder(name.trim().isEmpty ? 'New folder' : name.trim()));

  /// Renames [entry] to [to]. Fails with a message for the dialog to show.
  Future<void> rename(Entry entry, String to) => store.rename(entry.name, to.trim());

  /// Moves [names] to the trash, with an undo.
  Future<void> trash(Set<String> names) async {
    final thrown = <Trashed>[];
    for (final name in names) {
      try {
        thrown.add(await environment.trash.throwAway(store.pathOf(name)));
      } on Exception catch (e) {
        _tell(FilesNotice('Could not move $name to the trash: $e'));
      }
    }
    await store.reload();
    if (thrown.isEmpty) return;
    final what = thrown.length == 1 ? environment.files.fs.path.basename(thrown.single.from) : '${thrown.length} items';
    _tell(FilesNotice('$what moved to the trash', action: 'undo', onAction: () => _putBack(thrown)));
  }

  /// Moves [names] into the folder at [path], with an undo. If [path] is the
  /// trash, trashes them instead.
  Future<void> moveTo(Set<String> names, String path) async {
    final p = environment.files.fs.path;
    if (p.equals(path, environment.trash.files)) return trash(names);
    final List<(String, String)> moved;
    try {
      moved = await store.move(names, path);
    } on FolderFilesException catch (e) {
      return _tell(FilesNotice(e.message));
    } on Exception catch (e) {
      return _tell(FilesNotice('Could not move that: $e'));
    }
    if (moved.isEmpty) return;
    final what = moved.length == 1 ? p.basename(moved.single.$1) : '${moved.length} items';
    final where = p.equals(path, environment.home) ? 'Home' : p.basename(path);
    _tell(FilesNotice('$what moved to $where', action: 'undo', onAction: () => _moveBack(moved)));
  }

  /// Moves [names] into [folder], a subfolder of the open folder.
  Future<void> moveInto(Set<String> names, String folder) => moveTo(names, store.pathOf(folder));

  Future<void> _moveBack(List<(String, String)> moved) async {
    for (final (from, to) in moved) {
      try {
        await environment.files.putBack(to, from);
      } on Exception catch (e) {
        _tell(FilesNotice('$e'));
      }
    }
    await store.reload();
  }

  /// Where [names] could be moved from here: the folders above, the subfolders
  /// here except those being moved, and the places except the trash and the
  /// current folder.
  List<({String name, String path})> destinationsFor(Set<String> names) {
    final here = store.path;
    final seen = <String>{?here};
    return [
      for (final crumb in store.trail.reversed)
        if (seen.add(crumb.path)) (name: crumb.name, path: crumb.path),
      for (final entry in state.entries)
        if (entry is FolderEntry && !names.contains(entry.name) && seen.add(store.pathOf(entry.name)))
          (name: entry.name, path: store.pathOf(entry.name)),
      for (final place in _places)
        if (place.kind != PlaceKind.trash && seen.add(place.path)) (name: place.name, path: place.path),
    ];
  }

  Future<void> _putBack(List<Trashed> thrown) async {
    for (final t in thrown) {
      try {
        await environment.trash.putBack(t);
      } on Exception catch (e) {
        _tell(FilesNotice('Could not put ${environment.files.fs.path.basename(t.from)} back: $e'));
      }
    }
    await store.reload();
  }

  Future<void> _try(Future<void> Function() change) async {
    try {
      await change();
    } on FolderFilesException catch (e) {
      _tell(FilesNotice(e.message));
    } on Exception catch (e) {
      _tell(FilesNotice('That could not be done: $e'));
    }
  }

  void _tell(FilesNotice notice) {
    if (!_notices.isClosed) _notices.add(notice);
  }

  @override
  void dispose() {
    unawaited(_closeNotes());
    store.removeListener(notifyListeners);
    store.dispose();
    _notices.close();
    super.dispose();
  }
}
