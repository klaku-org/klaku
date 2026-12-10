import 'dart:convert';

import 'package:file/file.dart';

import '../../domain/start.dart';

/// The start screen's tiles, in a JSON file: `start.json` in the launcher's
/// own folder.
///
/// Read leniently: a missing or broken file is no tiles kept, and a tile
/// this version cannot read is left out.
class StartFile {
  StartFile(this.file);

  final File file;

  /// The tiles kept, in order; null when none have been.
  Future<List<StartTile>?> read() async {
    try {
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json case {'tiles': final List<Object?> tiles}) {
        return [for (final tile in tiles) ?StartTile.fromJson(tile)];
      }
    } on FormatException {
      // A broken file is as good as none.
    }
    return null;
  }

  /// Keeps [tiles], written to a file beside it and moved over, so a write
  /// cut short leaves the last one whole.
  Future<void> write(List<StartTile> tiles) async {
    await file.parent.create(recursive: true);
    final temp = file.fileSystem.file('${file.path}.tmp');
    await temp.writeAsString(
      const JsonEncoder.withIndent('  ').convert({'tiles': [for (final tile in tiles) tile.toJson()]}),
      flush: true,
    );
    await temp.rename(file.path);
  }
}
