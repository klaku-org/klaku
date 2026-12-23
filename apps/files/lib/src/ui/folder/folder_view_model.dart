import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show SingleActivator;
import 'package:klaku_app/klaku_app.dart';

import '../../data/repositories/folder_store.dart';
import '../../data/services/environment.dart';
import '../../data/services/files_prefs.dart';
import '../../data/services/folder_files.dart';
import '../../data/services/trash.dart';
import '../../domain/entry.dart';
import '../../domain/place.dart';
import '../strings.dart';
import 'entries.dart';
import 'folder_state.dart';

/// Something to tell the person, shown as a toast: something done that can be
/// undone, or something that failed. A [detail] is the system's own reason,
/// shown as it gives it.
@immutable
sealed class FilesNotice {
  const FilesNotice({this.onUndo});

  /// Undoes what was done, where it can be.
  final VoidCallback? onUndo;
}

class CouldNotOpen extends FilesNotice {
  const CouldNotOpen(this.name, this.detail);
  final String name;
  final String detail;
}

class CouldNotStart extends FilesNotice {
  const CouldNotStart(this.app, this.detail);
  final String app;
  final String detail;
}

class Pinned extends FilesNotice {
  const Pinned(this.app);
  final String app;
}

class CouldNotPin extends FilesNotice {
  const CouldNotPin(this.app, this.detail);
  final String app;
  final String detail;
}

class CouldNotKeepSettings extends FilesNotice {
  const CouldNotKeepSettings(this.detail);
  final String detail;
}

class CanBeTakenOut extends FilesNotice {
  const CanBeTakenOut(this.device);
  final String device;
}

class CouldNotEject extends FilesNotice {
  const CouldNotEject(this.device, this.detail);
  final String device;
  final String detail;
}

class CouldNotTrash extends FilesNotice {
  const CouldNotTrash(this.name, this.detail);
  final String name;
  final String detail;
}

/// [count] things moved to the trash: [name] where it was one.
class MovedToTrash extends FilesNotice {
  const MovedToTrash(this.count, {this.name, super.onUndo});
  final int count;
  final String? name;
}

/// [count] things moved into [to], or home where it is null: [name] where it
/// was one.
class Moved extends FilesNotice {
  const Moved(this.count, {this.name, this.to, super.onUndo});
  final int count;
  final String? name;
  final String? to;
}

/// A change the folder refused, for [problem], with [name].
class CannotDo extends FilesNotice {
  const CannotDo(this.problem, this.name);
  final FolderFilesProblem problem;
  final String name;
}

class CouldNotMove extends FilesNotice {
  const CouldNotMove(this.detail);
  final String detail;
}

class CouldNotPutBack extends FilesNotice {
  const CouldNotPutBack(this.name, this.detail);
  final String name;
  final String detail;
}

/// Something failed, for the system's reason [detail].
class Failed extends FilesNotice {
  const Failed(this.detail);
  final String detail;
}

/// Files' logic over one folder at a time: which folder is open and how it's
/// shown, the back/forward history, and operations on its contents. Opens at
/// [at], or the home folder. Its notices are messages for the person, as they
/// occur.
class FolderViewModel extends KViewModel<FilesNotice> {
  FolderViewModel(this.environment, {this.at})
    : store = FolderStore(files: environment.files, home: environment.home, named: {environment.trash.files: 'Trash'}) {
    store.addListener(notifyListeners);
    environment.settings.watch(FilesPrefs.look).addListener(notifyListeners);
    _settingsFailures = environment.settings.failures.listen((error) => tell(CouldNotKeepSettings('$error')));
  }

  final FilesEnvironment environment;
  final FolderStore store;

  /// The folder [start] opens, for a phone's single-folder page; the home
  /// folder when null.
  final String? at;

  late final StreamSubscription<Object> _settingsFailures;
  final _back = <String>[];
  final _forward = <String>[];
  var _places = const <Place>[];
  var _sortBy = EntrySort.name;
  var _ascending = true;
  var _query = '';

  /// The sidebar places.
  List<Place> get places => _places;

  /// Whether there's a folder to go back to.
  bool get canGoBack => _back.isNotEmpty;

  /// Whether there's a folder to go forward to.
  bool get canGoForward => _forward.isNotEmpty;

  /// How the folder is shown: as tiles, or a list, as the setting says,
  /// however it was changed.
  FolderLook get look => environment.settings.get(FilesPrefs.look);

  /// The open folder as the views draw it: the search results, in the chosen
  /// sort order, folders first.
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
      look: look,
      layoutOf: (columns) => store.layoutFor(columns, [for (final e in shown) (e.name, FolderState.sizeOf(e))]),
      loading: store.loading,
      query: _query,
      sortBy: _sortBy,
      ascending: _ascending,
    );
  }

  static Iterable<String> _words(Entry entry) => [entry.name, if (entry is AppEntry) entry.label];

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

  /// Reads the settings and places, and opens [at], or the home folder.
  @override
  Future<void> start() => startAt(at ?? environment.home);

  /// Reads the settings and places, and opens the folder at [path], for a
  /// phone's single-folder page.
  Future<void> startAt(String path) async {
    await environment.settings.load();
    await Future.wait([store.open(path), _readPlaces()]);
  }

  /// Reads the sidebar places: the home's standard folders and the trash, then
  /// the user's added folders, then devices.
  Future<void> _readPlaces() async {
    final fs = environment.files.fs;
    final read = await environment.places.read();
    _places = [
      ...read.where((p) => !p.isDevice),
      for (final path in environment.settings.get(FilesPrefs.kept))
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
      tell(CanBeTakenOut(place.name));
    } on Exception catch (e) {
      tell(CouldNotEject(place.name, '$e'));
    }
    await _readPlaces();
  }

  /// Whether the folder at [path] is in the sidebar.
  bool isKept(String path) => environment.settings.get(FilesPrefs.kept).contains(path);

  /// Adds the folder [entry], in the open folder, to the sidebar.
  Future<void> keep(Entry entry) async {
    final path = store.pathOf(entry.name);
    if (entry is! FolderEntry || isKept(path)) return;
    environment.settings.set(FilesPrefs.kept, [...environment.settings.get(FilesPrefs.kept), path]);
    await _readPlaces();
  }

  /// Removes [place] from the sidebar. The folder itself isn't touched.
  Future<void> unkeep(Place place) async {
    environment.settings.set(FilesPrefs.kept, [
      for (final p in environment.settings.get(FilesPrefs.kept))
        if (p != place.path) p,
    ]);
    await _readPlaces();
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
    await store.open(path);
  }

  /// Goes back to the previously open folder.
  Future<void> back() async {
    if (_back.isEmpty) return;
    if (store.path case final here?) _forward.add(here);
    _query = '';
    await store.open(_back.removeLast());
  }

  /// Goes forward to the folder last gone back from.
  Future<void> forward() async {
    if (_forward.isEmpty) return;
    if (store.path case final here?) _back.add(here);
    _query = '';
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
      tell(CouldNotOpen(entry.name, '$e'));
    }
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

  void showAs(FolderLook look) => environment.settings.set(FilesPrefs.look, look);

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
        tell(CouldNotTrash(name, '$e'));
      }
    }
    await store.reload();
    if (thrown.isEmpty) return;
    final one = thrown.length == 1 ? environment.files.fs.path.basename(thrown.single.from) : null;
    tell(MovedToTrash(thrown.length, name: one, onUndo: () => _putBack(thrown)));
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
      return tell(CannotDo(e.problem, e.name));
    } on Exception catch (e) {
      return tell(CouldNotMove('$e'));
    }
    if (moved.isEmpty) return;
    tell(
      Moved(
        moved.length,
        name: moved.length == 1 ? p.basename(moved.single.$1) : null,
        to: p.equals(path, environment.home) ? null : p.basename(path),
        onUndo: () => _moveBack(moved),
      ),
    );
  }

  /// Moves [names] into [folder], a subfolder of the open folder.
  Future<void> moveInto(Set<String> names, String folder) => moveTo(names, store.pathOf(folder));

  Future<void> _moveBack(List<(String, String)> moved) async {
    for (final (from, to) in moved) {
      try {
        await environment.files.putBack(to, from);
      } on Exception catch (e) {
        tell(Failed('$e'));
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
        tell(CouldNotPutBack(environment.files.fs.path.basename(t.from), '$e'));
      }
    }
    await store.reload();
  }

  Future<void> _try(Future<void> Function() change) async {
    try {
      await change();
    } on FolderFilesException catch (e) {
      tell(CannotDo(e.problem, e.name));
    } on Exception catch (e) {
      tell(Failed('$e'));
    }
  }

  static const _file = EntityArg('file', 'file', 'A file or folder in the open folder, by its name.');
  static const _path = StringArg('path', 'A folder, by its full path.');
  static const _searched = StringArg('query', 'Words in the names to show; empty shows every one.');
  static const _name = StringArg('name', 'The name.');

  /// [args]' file in the open folder, or a [CommandError] if there is none.
  Entry _entryOf(CommandArgs args) {
    final name = args(_file);
    return store.entries.where((entry) => entry.name == name).firstOrNull ??
        (throw CommandError('No $name in ${store.path}'));
  }

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'folder',
      description: 'The open folder: its path, and what is in it as shown, folders first.',
      label: (context) => stringsOf(context).folder,
      effect: CommandEffect.read,
      result: {
        'type': 'object',
        'properties': {
          'path': {'type': 'string'},
          'entries': {
            'type': 'array',
            'items': {
              ...AppEntity.schema('file'),
              'properties': {
                ...(AppEntity.schema('file')['properties']! as Map<String, Object?>),
                'folder': {'type': 'boolean'},
              },
            },
          },
        },
        'required': ['path', 'entries'],
      },
      run: (_) => {
        'path': store.path,
        'entries': [
          for (final entry in state.entries)
            {...AppEntity(kind: 'file', id: entry.name, name: entry.name).toJson(), 'folder': entry is FolderEntry},
        ],
      },
    ),
    AppCommand(
      id: 'go',
      description: 'Opens a folder, by its full path.',
      label: (context) => stringsOf(context).go,
      effect: CommandEffect.change,
      arguments: const [_path],
      run: (args) => go(args(_path)),
    ),
    AppCommand(
      id: 'back',
      description: 'Goes back to the folder open before.',
      label: (context) => stringsOf(context).back,
      effect: CommandEffect.change,
      keys: const [SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true)],
      enabled: () => canGoBack,
      run: (_) => back(),
    ),
    AppCommand(
      id: 'forward',
      description: 'Goes forward again, to the folder gone back from.',
      label: (context) => stringsOf(context).forward,
      effect: CommandEffect.change,
      keys: const [SingleActivator(LogicalKeyboardKey.arrowRight, alt: true)],
      enabled: () => canGoForward,
      run: (_) => forward(),
    ),
    AppCommand(
      id: 'up',
      description: 'Opens the folder the open one is in.',
      label: (context) => stringsOf(context).up,
      effect: CommandEffect.change,
      keys: const [SingleActivator(LogicalKeyboardKey.arrowUp, alt: true)],
      run: (_) => up(),
    ),
    AppCommand(
      id: 'reload',
      description: 'Reads the open folder again.',
      label: (context) => stringsOf(context).reload,
      effect: CommandEffect.change,
      keys: const [SingleActivator(LogicalKeyboardKey.f5)],
      run: (_) => store.reload(),
    ),
    AppCommand(
      id: 'open',
      description: 'Opens a file in the app that handles it, or a folder in Files.',
      label: (context) => stringsOf(context).open,
      effect: CommandEffect.change,
      arguments: const [_file],
      run: (args) => open(_entryOf(args)),
    ),
    AppCommand(
      id: 'search',
      description: 'Shows only what has these words in its name.',
      label: (context) => stringsOf(context).search,
      effect: CommandEffect.change,
      arguments: const [_searched],
      run: (args) => search(args(_searched)),
    ),
    AppCommand(
      id: 'new_folder',
      description: 'Makes a folder in the open folder.',
      label: (context) => stringsOf(context).newFolder,
      effect: CommandEffect.change,
      arguments: const [_name],
      run: (args) => newFolder(args(_name)),
    ),
    AppCommand(
      id: 'trash',
      description: 'Moves a file or folder in the open folder to the trash.',
      label: (context) => stringsOf(context).moveToTrash,
      effect: CommandEffect.destroy,
      arguments: const [_file],
      run: (args) => trash({_entryOf(args).name}),
    ),
  ];

  @override
  void dispose() {
    _settingsFailures.cancel();
    environment.settings.watch(FilesPrefs.look).removeListener(notifyListeners);
    store.removeListener(notifyListeners);
    store.dispose();
    super.dispose();
  }
}
