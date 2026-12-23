import 'dart:async';
import 'dart:convert';
import 'dart:io' show FileSystemMoveEvent;

import 'package:file/file.dart';

/// Writes [contents] to [file] atomically: it writes a hidden temporary file
/// next to it and renames it over the target, so an interrupted write leaves
/// the previous version intact, and nothing listing the folder mistakes the
/// partial file for a real one.
///
/// Creates the folder if it's missing, unless [makesFolder] is false. Use false
/// for files inside the user's own folders, which a write must not recreate
/// after the user deleted them.
///
/// {@category Platform}
Future<void> writeAtomically(File file, String contents, {bool makesFolder = true}) async {
  if (makesFolder) await file.parent.create(recursive: true);
  final temp = file.parent.childFile('.${file.basename}.tmp');
  await temp.writeAsString(contents, flush: true);
  await temp.rename(file.path);
}

/// A JSON file an app keeps, such as its settings, a layout, or learned words.
///
/// Reads are lenient, since the file is the app's own and only stores
/// preferences: a missing or malformed file reads as null (or an empty map from
/// [readMap]), so callers fall back to their defaults. Writes replace the whole
/// file atomically.
///
/// {@category Platform}
class JsonFile {
  JsonFile(this.file, {this.makesFolder = true});

  final File file;

  /// Whether a write creates the file's folder when it's missing. See
  /// [writeAtomically].
  final bool makesFolder;

  Future<Object?> read() async {
    try {
      return jsonDecode(await file.readAsString());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// The file's top-level object, or an empty map if it doesn't contain one.
  /// Settings files take this form and are read key by key.
  Future<Map<String, Object?>> readMap() async => switch (await read()) {
    final Map<String, Object?> json => json,
    _ => {},
  };

  Future<void> write(Object json) async {
    await writeAtomically(file, const JsonEncoder.withIndent('  ').convert(json), makesFolder: makesFolder);
    _written.add(file);
  }

  /// Writes [changes] over the file's contents, keeping keys it doesn't
  /// mention, so settings written by a newer version survive a write by an
  /// older one.
  Future<void> merge(Map<String, Object?> changes) async => write({...await readMap(), ...changes});

  /// Emits whenever the file may have changed, by this process or another.
  /// A write through any [JsonFile] in this process is told at once, on any
  /// file system. Other processes' writes are seen by watching the parent
  /// folder, because writes replace the file by renaming over it, on a file
  /// system that can watch: not a memory one.
  Stream<void> get changes {
    late final StreamController<void> out;
    final subscriptions = <StreamSubscription<void>>[];
    var cancelled = false;
    Future<void> watch() async {
      try {
        await file.parent.create(recursive: true);
        final watched = file.parent
            .watch()
            .where((e) => e.path == file.path || (e is FileSystemMoveEvent && e.destination == file.path))
            .listen((_) => out.add(null), onError: (Object _) {});
        if (cancelled) {
          await watched.cancel();
          return;
        }
        subscriptions.add(watched);
      } on UnsupportedError {
        // A file system that cannot watch, such as a memory one: only this
        // process's writes are told.
      } on FileSystemException {
        // A folder that cannot be made or watched: likewise.
      }
    }

    out = StreamController<void>(
      onListen: () {
        subscriptions.add(
          _written.stream
              .where((written) => written.fileSystem == file.fileSystem && written.path == file.path)
              .listen((_) => out.add(null)),
        );
        watch();
      },
      onCancel: () async {
        cancelled = true;
        await Future.wait([for (final s in subscriptions) s.cancel()]);
      },
    );
    return out.stream;
  }

  /// Every file written through a [JsonFile] in this process, as it is
  /// written.
  static final _written = StreamController<File>.broadcast(sync: true);
}

/// The folder for settings on Linux, per the XDG base directory spec:
/// `$XDG_CONFIG_HOME`, or `~/.config` if unset.
///
/// {@category Platform}
String configHome(Map<String, String> environment) =>
    environment['XDG_CONFIG_HOME'] ?? '${environment['HOME'] ?? '.'}/.config';
