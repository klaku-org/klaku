import 'dart:async';

import 'package:file/file.dart' show FileSystemException;
import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../../domain/folder_layout.dart';
import '../../domain/place.dart';
import '../services/desktop_file.dart';
import '../services/folder_files.dart';

/// The folder open, and what is in it, kept as the folder is: read again
/// when anything in it changes, by Files or anything else, a moment after
/// the changes stop. The folders above it make its trail, from [home] or,
/// outside it, from the root.
///
/// What [named] names is a place of its own, called that and with no trail
/// above it: the trash, whose folder is deep in the home.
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

  /// How long the folder is left to settle after a change before it is
  /// read again, so a copy of many files reads once.
  final Duration settle;

  String? _path;
  var _entries = const <Entry>[];
  var _layout = const FolderLayout();
  var _trail = const <Crumb>[];
  var _loading = false;
  StreamSubscription<void>? _watch;
  Timer? _settling;
  var _reading = 0;

  /// The folder open; none until [open].
  String? get path => _path;

  /// What is in it, as it was last read, in no order, each in the colour
  /// its tile was given.
  List<Entry> get entries => _entries;

  /// How its tiles are arranged.
  FolderLayout get layout => _layout;

  /// The folders above it, the farthest first.
  List<Crumb> get trail => _trail;

  /// Being read for the first time: nothing to show yet.
  bool get loading => _loading;

  /// The folder's name, as its title: a place's own, `Home`, or its last
  /// part.
  String get name {
    final path = _path;
    if (path == null) return '';
    if (named[path] case final name?) return name;
    if (_same(path, home)) return 'Home';
    if (path == '/') return 'Computer';
    return files.fs.path.basename(path);
  }

  /// Opens the folder at [path]: reads it and its trail, and watches it.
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

  /// Reads the folder again, now.
  Future<void> reload() async {
    final path = _path;
    if (path == null) return;
    final reading = ++_reading;
    final (entries, layout) = await (files.list(path), files.readLayout(path)).wait;
    // A later read, or another folder opened since, has the last word.
    if (reading != _reading || path != _path) return;
    _layout = layout;
    _entries = [for (final e in entries) layout.swatches[e.name] == null ? e : e.withSwatch(layout.swatches[e.name])];
    _loading = false;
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

  /// The path of [name] in the folder open.
  String pathOf(String name) => files.fs.path.join(_path!, name);

  /// Makes a folder here; its name.
  Future<String> newFolder([String name = 'New folder']) => _changing(() => files.newFolder(_path!, name));

  /// Makes an empty note here; its name.
  Future<String> newNote() => _changing(() => files.newNote(_path!));

  /// Puts [app] here as a `.desktop` file; its name.
  Future<String> newApp(DesktopFile app) => _changing(() => files.newApp(_path!, app));

  /// Renames [from] to [to], its tile kept where it was.
  Future<void> rename(String from, String to) => _changing(() async {
    await files.rename(_path!, from, to);
    await reload();
    if (_layout.sizes.containsKey(from) ||
        _layout.swatches.containsKey(from) ||
        _layout.places.values.any((p) => p.containsKey(from))) {
      await _keep(_layout.renamed(from, to));
    }
  });

  /// Where its tiles are on a board [columns] wide, [shown] in the order
  /// they go in where it has not been arranged, each at the size it starts.
  KTileLayout layoutFor(int columns, List<(String, KTileSize)> shown) => _layout.layoutFor(columns, shown);

  /// Keeps [layout] as the folder arranged at its width.
  Future<void> arrange(KTileLayout layout) => _keep(_layout.arranged(layout));

  /// Makes [name]'s tile [size], at each width arranged on.
  Future<void> resize(String name, KTileSize size, List<(String, KTileSize)> shown) =>
      _keep(_layout.resized(name, size, shown));

  Future<void> recolour(String name, KSwatchName? swatch) => _keep(_layout.recoloured(name, swatch));

  /// [layout] kept, without what has gone from the folder, and shown at
  /// once; written in the folder, where a folder that cannot be written
  /// to keeps it until it is left.
  Future<void> _keep(FolderLayout layout) async {
    final path = _path!;
    _layout = layout.keeping({for (final e in _entries) e.name});
    _entries = [for (final e in _entries) e.withSwatch(_layout.swatches[e.name] ?? e.swatch)];
    notifyListeners();
    try {
      await files.writeLayout(path, _layout);
    } on FileSystemException {
      // Not written: kept here alone, as long as the folder is open.
    }
  }

  /// Moves [names] from here into the folder at [to].
  Future<List<(String, String)>> move(Iterable<String> names, String to) =>
      _changing(() => files.move(_path!, names, to));

  /// A change, then the folder read at once: a file system that cannot
  /// watch would not say, and one that can says later.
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
    super.dispose();
  }
}
