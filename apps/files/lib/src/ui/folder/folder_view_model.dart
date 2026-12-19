import 'dart:async';

import 'package:flutter/foundation.dart';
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

/// Something to tell the person, a toast's worth: a thing done that can be
/// undone, or a thing that could not be done.
@immutable
class FilesNotice {
  const FilesNotice(this.message, {this.action, this.onAction});

  final String message;

  /// The action's words, lower case: `undo`.
  final String? action;
  final VoidCallback? onAction;
}

/// Files at work over one folder at a time: which is open and how it is
/// shown, where it was before, and what is done to what is in it. Opens
/// at the home.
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

  /// What to tell the person, as it happens.
  Stream<FilesNotice> get notices => _notices.stream;

  /// The places down the side.
  List<Place> get places => _places;

  /// Whether there is a folder to go back to.
  bool get canGoBack => _back.isNotEmpty;

  /// Whether there is a folder gone back from to go to again.
  bool get canGoForward => _forward.isNotEmpty;

  /// The folder open, as the views draw it: what the search finds, in the
  /// order asked for, folders first.
  FolderState get state {
    final query = _query.toLowerCase();
    final shown = [
      for (final entry in store.entries)
        if (query.isEmpty || _words(entry).any((w) => w.toLowerCase().contains(query))) entry,
    ]..sort(_compare);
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

  /// Reads the settings and the places, and opens the home.
  Future<void> start() => startAt(environment.home);

  /// Reads the settings and the places, and opens the folder at [path]: a
  /// phone's page of one folder.
  Future<void> startAt(String path) async {
    _settings = await environment.settings.read();
    _look = _settings.tiles ? FolderLook.tiles : FolderLook.list;
    await Future.wait([store.open(path), _readPlaces()]);
  }

  /// The home's own folders and the trash, then the folders kept, then
  /// the devices, as the sidebar has them.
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

  /// Ejects [place], a device; where a folder on it is open, the home
  /// opens first, so nothing of it is in use.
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

  /// Whether the folder at [path] is kept in the sidebar.
  bool isKept(String path) => _settings.kept.contains(path);

  /// Keeps the folder [entry], in the folder open, in the sidebar.
  Future<void> keep(Entry entry) async {
    final path = store.pathOf(entry.name);
    if (entry is! FolderEntry || isKept(path)) return;
    await _saveSettings(_settings.copyWith(kept: [..._settings.kept, path]));
    await _readPlaces();
  }

  /// Takes [place] out of the sidebar; the folder stays where it is.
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

  /// Opens the folder at [path], the one open now kept to go back to.
  Future<void> go(String path) async {
    if (store.path case final from? when from != path) {
      _back.add(from);
      // Somewhere new: what was gone back from is no longer ahead, as in a
      // browser.
      _forward.clear();
    }
    _query = '';
    await store.open(path);
  }

  /// Back to the folder open before.
  Future<void> back() async {
    if (_back.isEmpty) return;
    if (store.path case final here?) _forward.add(here);
    _query = '';
    await store.open(_back.removeLast());
  }

  /// On to the folder gone back from.
  Future<void> forward() async {
    if (_forward.isEmpty) return;
    if (store.path case final here?) _back.add(here);
    _query = '';
    await store.open(_forward.removeLast());
  }

  /// Up to the folder this one is in, as its trail's last step.
  Future<void> up() async {
    if (store.trail.lastOrNull case final parent?) await go(parent.path);
  }

  /// Opens [entry]: a folder in place, anything else in the app made for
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

  /// Keeps the tiles where they were put, at the board's width.
  Future<void> arrange(KTileLayout layout) => store.arrange(layout);

  /// Makes [name]'s tile [size], the rest making way.
  Future<void> resize(String name, KTileSize size) =>
      store.resize(name, size, [for (final e in state.entries) (e.name, FolderState.sizeOf(e))]);

  /// [name] coloured [swatch]; its own colour again where null.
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

  /// Makes a folder here called [name], or the next free name.
  Future<void> newFolder(String name) => _try(() => store.newFolder(name.trim().isEmpty ? 'New folder' : name.trim()));

  /// Makes an empty note here, and opens it.
  Future<void> newNote() => _try(() async {
    final name = await store.newNote();
    await environment.opener.open(store.pathOf(name));
  });

  /// Renames [entry] to [to]; fails with the reason in words, for the
  /// dialog that asked to say.
  Future<void> rename(Entry entry, String to) => store.rename(entry.name, to.trim());

  /// Moves [names] to the trash, with a way to put them back.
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

  /// Moves [names] into the folder at [path], with a way to move them
  /// back; to the trash, where that is the trash.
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

  /// Moves [names] into [folder], a folder in the one open.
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

  /// Where [names] could be moved to from here: the folders above, the
  /// folders here but those moving, and the places but the trash and here.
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
    store.removeListener(notifyListeners);
    store.dispose();
    _notices.close();
    super.dispose();
  }
}
