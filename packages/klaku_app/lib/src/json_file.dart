import 'dart:convert';
import 'dart:io' show FileSystemMoveEvent;

import 'package:file/file.dart';

/// Writes [contents] to [file] by way of a hidden file beside it, renamed
/// over it, so a write cut short leaves the last one whole and nothing that
/// lists the folder takes the half-written one for a file of its own.
///
/// The folder is made where it is missing, unless [makesFolder] is false:
/// for a file kept inside a folder of the person's, which a write must not
/// bring back once they have deleted it.
Future<void> writeAtomically(File file, String contents, {bool makesFolder = true}) async {
  if (makesFolder) await file.parent.create(recursive: true);
  final temp = file.parent.childFile('.${file.basename}.tmp');
  await temp.writeAsString(contents, flush: true);
  await temp.rename(file.path);
}

/// A JSON file an app keeps: its settings, a layout, words it has learned.
///
/// Read leniently, since the file is the app's own and only ever a cache of
/// choices: missing or broken, it is null, and [readMap] an empty map, so a
/// reader falls back to its defaults. Written whole and atomically.
class JsonFile {
  JsonFile(this.file, {this.makesFolder = true});

  final File file;

  /// Whether a write makes the file's folder where it is missing; see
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

  /// The file's object, or an empty one where it holds none: the form
  /// every settings file takes, its keys read one by one.
  Future<Map<String, Object?>> readMap() async => switch (await read()) {
    final Map<String, Object?> json => json,
    _ => {},
  };

  Future<void> write(Object json) =>
      writeAtomically(file, const JsonEncoder.withIndent('  ').convert(json), makesFolder: makesFolder);

  /// Writes [changes] over what the file holds, keeping the keys it does not
  /// name, so a newer version's settings survive an older one's write.
  Future<void> merge(Map<String, Object?> changes) async => write({...await readMap(), ...changes});

  /// An event whenever the file may have changed, by this process or
  /// another. Watched through its folder, as a write renames a file over it.
  Stream<void> get changes async* {
    await file.parent.create(recursive: true);
    yield* file.parent
        .watch()
        .where((event) => event.path == file.path || (event is FileSystemMoveEvent && event.destination == file.path))
        .map((_) {});
  }
}

/// The folder settings go in on Linux, by the XDG base directory spec:
/// `$XDG_CONFIG_HOME`, or `~/.config` where that is unset.
String configHome(Map<String, String> environment) =>
    environment['XDG_CONFIG_HOME'] ?? '${environment['HOME'] ?? '.'}/.config';
