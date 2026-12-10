import 'dart:convert';

import 'package:file/file.dart';

import '../../domain/start.dart';

/// The start screen, in a JSON file: `start.json` in the launcher's own
/// folder.
///
/// Read leniently: a missing or broken file is no start kept, and what this
/// version cannot read is left out. A file from before tiles had places is
/// read as tiles in order, with none.
class StartFile {
  StartFile(this.file);

  final File file;

  /// The start kept; null when none has been.
  Future<Start?> read() async {
    try {
      if (!await file.exists()) return null;
      return Start.fromJson(jsonDecode(await file.readAsString()));
    } on FormatException {
      // A broken file is as good as none.
    }
    return null;
  }

  /// Keeps [start], written to a file beside it and moved over, so a write
  /// cut short leaves the last one whole.
  Future<void> write(Start start) async {
    await file.parent.create(recursive: true);
    final temp = file.fileSystem.file('${file.path}.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(start.toJson()), flush: true);
    await temp.rename(file.path);
  }
}
