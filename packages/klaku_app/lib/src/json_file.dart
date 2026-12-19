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

  Future<void> write(Object json) =>
      writeAtomically(file, const JsonEncoder.withIndent('  ').convert(json), makesFolder: makesFolder);

  /// Writes [changes] over the file's contents, keeping keys it doesn't
  /// mention, so settings written by a newer version survive a write by an
  /// older one.
  Future<void> merge(Map<String, Object?> changes) async => write({...await readMap(), ...changes});

  /// Emits whenever the file may have changed, by this process or another.
  /// Watches the parent folder, because writes replace the file by renaming
  /// over it.
  Stream<void> get changes async* {
    await file.parent.create(recursive: true);
    yield* file.parent
        .watch()
        .where((event) => event.path == file.path || (event is FileSystemMoveEvent && event.destination == file.path))
        .map((_) {});
  }
}

/// The folder for settings on Linux, per the XDG base directory spec:
/// `$XDG_CONFIG_HOME`, or `~/.config` if unset.
String configHome(Map<String, String> environment) =>
    environment['XDG_CONFIG_HOME'] ?? '${environment['HOME'] ?? '.'}/.config';
