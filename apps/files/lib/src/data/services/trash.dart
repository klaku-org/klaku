import 'package:file/file.dart';

/// The trash, following the freedesktop.org Trash spec: a deleted item is moved
/// into [root]'s `files` folder, and a `.trashinfo` file in `info` records its
/// original path and deletion time, so Files or any spec-compliant file manager
/// can restore it.
class Trash {
  Trash({required this.fs, required this.root, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final FileSystem fs;

  /// The trash folder, e.g. `~/.local/share/Trash`.
  final String root;

  final DateTime Function() _now;

  /// The folder holding trashed items.
  String get files => fs.path.join(root, 'files');

  String get _info => fs.path.join(root, 'info');

  /// Moves [path] to the trash, and returns where it went, for restoring it.
  Future<Trashed> throwAway(String path) async {
    await fs.directory(files).create(recursive: true);
    await fs.directory(_info).create(recursive: true);
    final name = await _freeName(fs.path.basename(path));
    final info = fs.file(fs.path.join(_info, '$name.trashinfo'));
    // Written first, as the spec asks, so nothing in the trash lacks one.
    await info.writeAsString('[Trash Info]\nPath=${_encode(fs.path.absolute(path))}\nDeletionDate=${_date(_now())}\n');
    final to = fs.path.join(files, name);
    try {
      await (fs.isDirectorySync(path) ? fs.directory(path) : fs.file(path)).rename(to);
    } on FileSystemException {
      await info.delete();
      rethrow;
    }
    return Trashed(from: path, at: to, info: info.path);
  }

  /// Restores [trashed] to its original location, unless something else is
  /// there now.
  Future<void> putBack(Trashed trashed) async {
    if (await fs.type(trashed.from) != FileSystemEntityType.notFound) {
      throw FileSystemException('Something else is where it was', trashed.from);
    }
    await (fs.isDirectorySync(trashed.at) ? fs.directory(trashed.at) : fs.file(trashed.at)).rename(trashed.from);
    await fs.file(trashed.info).delete();
  }

  Future<String> _freeName(String name) async {
    final dot = name.lastIndexOf('.');
    final stem = dot <= 0 ? name : name.substring(0, dot);
    final extension = dot <= 0 ? '' : name.substring(dot);
    var candidate = name;
    for (
      var n = 2;
      await fs.type(fs.path.join(files, candidate)) != FileSystemEntityType.notFound ||
          await fs.file(fs.path.join(_info, '$candidate.trashinfo')).exists();
      n++
    ) {
      candidate = '$stem.$n$extension';
    }
    return candidate;
  }

  /// [path] as a URI path, with every byte outside the unreserved set
  /// percent-encoded.
  static String _encode(String path) => Uri(path: path).path;

  /// Local time to the second, as the spec requires, e.g.
  /// `2026-12-15T22:14:03`.
  static String _date(DateTime t) => t.toIso8601String().split('.').first;
}

/// A trashed item: its original path, its current path, and its info file.
class Trashed {
  const Trashed({required this.from, required this.at, required this.info});

  final String from;
  final String at;
  final String info;
}
