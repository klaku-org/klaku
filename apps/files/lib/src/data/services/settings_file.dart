import 'dart:convert';

import 'package:file/file.dart';

import '../../domain/settings.dart';

/// Files' settings, in a JSON file: `settings.json` in `~/.config/klaku/files`
/// on the desktop.
///
/// Read leniently: a missing or broken file is no settings, a value this
/// version cannot read is that setting's default, and keys it does not know
/// are kept as they are for the version that does.
class SettingsFile {
  SettingsFile(this.file);

  final File file;

  Future<FilesSettings> read() async {
    final json = await _read();
    return FilesSettings(
      kept: [
        if (json['kept'] case final List<Object?> kept)
          for (final path in kept)
            if (path is String && path.isNotEmpty) path,
      ],
      tiles: json['look'] == 'tiles',
    );
  }

  Future<void> write(FilesSettings settings) async {
    final json = await _read()
      ..['kept'] = settings.kept
      ..['look'] = settings.tiles ? 'tiles' : 'list';
    await file.parent.create(recursive: true);
    final temp = file.fileSystem.file('${file.path}.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(json), flush: true);
    await temp.rename(file.path);
  }

  Future<Map<String, Object?>> _read() async {
    try {
      final json = jsonDecode(await file.readAsString());
      if (json is Map<String, Object?>) return json;
    } on FileSystemException {
      // No settings yet.
    } on FormatException {
      // Unreadable settings are no settings.
    }
    return {};
  }
}
