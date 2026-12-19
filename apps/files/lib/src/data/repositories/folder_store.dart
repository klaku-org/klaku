import 'dart:async';

import 'package:file/file.dart' show FileSystemException;
import 'package:flutter/foundation.dart';
import 'package:klaku_app/klaku_app.dart' show FolderLayout;
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../../domain/place.dart';
import '../services/desktop_file.dart';
import '../services/folder_files.dart';

/// The open folder and its contents, kept in sync with the file system: re-read
/// shortly after any change stops, whether made by Files or anything else. The
/// folders above it form its trail, starting at [home], or at the root for
/// folders outside it.
///
/// A folder listed in [named] is shown as a place of its own, with that name
/// and no trail: the trash, whose folder is deep inside the home.
class FolderStore extends ChangeNotifier {
  FolderStore({
    required this.files,
    required this.home,
    this.named = const {},
    this.settle = const Duration(milliseconds: 150),
  });

  final FolderFiles files;
  final String home;
  final Map<String, String> named;

  /// How long to wait after a change before re-reading the folder, so copying
  /// many files triggers only one read.
  final Duration settle;

  String? _path;
  var _entries = const <Entry>[];
  var _layout = const FolderLayout();
  var _trail = const <Crumb>[];
  var _loading = false;
  StreamSubscription<void>? _watch;
  Timer? _settling;
  var _reading = 0;

  /// The open folder's path. Null until [open] is called.
  String? get path => _path;

  /// The folder's contents as last read, unordered, each with its tile color
  /// applied.
  List<Entry> get entries => _entries;

  /// How the folder's tiles are arranged.
  FolderLayout get layout => _layout;

  /// The folders above this one, outermost first.
  List<Crumb> get trail => _trail;

  /// Whether the folder is being read for the first time, with nothing to show
  /// yet.
  bool get loading => _loading;

  /// The folder's display name: a place's own name such as `Home`, or the last
  /// path segment.
  String get name {
    final path = _path;
    if (path == null) return '';
    if (named[path] case final name?) return name;
    if (_same(path, home)) return 'Home';
    if (path == '/') return 'Computer';
    return files.fs.path.basename(path);
  }

  /// Opens the folder at [path]: reads its contents and trail, and starts
  /// watching it.
  Future<void> open(String path) async {
    final absolute = files.fs.path.normalize(files.fs.path.absolute(path));
    if (absolute == _path) return reload();
    _path = absolute;
    _entries = const [];
    _trail = const [];
    _loading = true;
    // Not waited for: the old watch's end changes nothing here, and a
    // file system that cannot watch may never say it has ended.
    unawaited(_watch?.cancel());
    _watch = files.watch(absolute).listen((_) => _changed());
    notifyListeners();
    await Future.wait([reload(), _readTrail(absolute)]);
  }

  /// Re-reads the folder immediately.
  Future<void> reload() async {
    final path = _path;
    if (path == null) return;
    final reading = ++_reading;
    final (entries, layout) = await (files.list(path), files.readLayout(path)).wait;
    // A later read, or another folder opened since, has the last word.
    if (reading != _reading || path != _path) return;
    _entries = entries;
    _loading = false;
    _show(layout);
  }

  /// Shows [layout], each entry in its color.
  void _show(FolderLayout layout) {
    _layout = layout;
    _entries = [for (final e in _entries) e.withSwatch(layout.swatches[e.name])];
    notifyListeners();
  }

  void _changed() {
    _settling?.cancel();
    _settling = Timer(settle, reload);
  }

  Future<void> _readTrail(String path) async {
    final p = files.fs.path;
    final steps = <String>[];
    if (!named.containsKey(path)) {
      final root = p.isWithin(home, path) ? home : (p.equals(path, home) ? null : '/');
      if (root != null) {
        for (var at = p.dirname(path); ; at = p.dirname(at)) {
          steps.insert(0, at);
          if (p.equals(at, root) || at == p.dirname(at)) break;
        }
      }
    }
    final trail = [
      for (final step in steps)
        Crumb(
          name: _same(step, home) ? 'Home' : (step == '/' ? 'Computer' : p.basename(step)),
          path: step,
          folders: await files.folders(step),
        ),
    ];
    if (path != _path) return;
    _trail = trail;
    notifyListeners();
  }

  bool _same(String a, String b) => files.fs.path.equals(a, b);

  /// The path of [name] in the open folder.
  String pathOf(String name) => files.fs.path.join(_path!, name);

  /// Creates a folder here and returns its name.
  Future<String> newFolder([String name = 'New folder']) => _changing(() => files.newFolder(_path!, name));

  /// Creates an empty note here and returns its name.
  Future<String> newNote() => _changing(() => files.newNote(_path!));

  /// Adds [app] here as a `.desktop` file and returns its name.
  Future<String> newApp(DesktopFile app) => _changing(() => files.newApp(_path!, app));

  /// Renames [from] to [to], keeping its tile in place.
  Future<void> rename(String from, String to) => _changing(() async {
    await files.rename(_path!, from, to);
    await reload();
    if (_layout.sizes.containsKey(from) ||
        _layout.swatches.containsKey(from) ||
        _layout.places.values.any((p) => p.containsKey(from))) {
      await _keep((layout) => layout.renamed(from, to));
    }
  });

  /// Tile positions on a board [columns] wide. [shown] lists each tile with its
  /// default size, in the order to place them where the folder hasn't been
  /// arranged.
  KTileLayout layoutFor(int columns, List<(String, KTileSize)> shown) => _layout.layoutFor(columns, shown);

  /// Saves [layout] as the folder's arrangement at its width.
  Future<void> arrange(KTileLayout layout) => _keep((kept) => kept.arranged(layout));

  /// Sets [name]'s tile to [size] at every width it's been arranged at.
  Future<void> resize(String name, KTileSize size, List<(String, KTileSize)> shown) =>
      _keep((layout) => layout.resized(name, size, shown));

  Future<void> recolour(String name, KSwatchName? swatch) => _keep((layout) => layout.recoloured(name, swatch));

  /// Applies [change] immediately, dropping entries that no longer exist, and
  /// saves it in the folder, applied to the layout there: another app showing
  /// the folder (Notes, coloring a note) may have changed it since it was read.
  /// If the folder isn't writable, the layout is kept in memory until the
  /// folder is closed.
  Future<void> _keep(FolderLayout Function(FolderLayout layout) change) async {
    final path = _path!;
    final names = {for (final e in _entries) e.name};
    FolderLayout changed(FolderLayout layout) => change(layout).keeping(names);
    _show(changed(_layout));
    try {
      final saved = await files.updateLayout(path, changed);
      if (path == _path) _show(saved);
    } on FileSystemException {
      // Not written: kept here alone, as long as the folder is open.
    }
  }

  /// Moves [names] from here into the folder at [to].
  Future<List<(String, String)>> move(Iterable<String> names, String to) =>
      _changing(() => files.move(_path!, names, to));

  /// Runs [change], then re-reads the folder immediately: a file system that
  /// can't watch wouldn't report it, and one that can reports it only later.
  Future<T> _changing<T>(Future<T> Function() change) async {
    try {
      return await change();
    } finally {
      await reload();
    }
  }

  @override
  void dispose() {
    _watch?.cancel();
    _settling?.cancel();
    // A read still under way finds no folder open, and leaves its result.
    _path = null;
    super.dispose();
  }
}
