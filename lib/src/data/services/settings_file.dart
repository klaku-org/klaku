import 'dart:convert';
import 'dart:io';

import '../../domain/note_color.dart';
import '../../domain/settings.dart';

/// The app's settings, in `$XDG_CONFIG_HOME/klaku-notes/settings.json`.
///
/// Read leniently, like the layout: a missing or broken file is no settings,
/// a value this version cannot read is that setting's default, and keys it
/// does not know are kept as they are for the version that does.
class SettingsFile {
  SettingsFile(this.file);

  final File file;

  static SettingsFile locate() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    final config = env['XDG_CONFIG_HOME'] ?? '$home/.config';
    return SettingsFile(File('$config/klaku-notes/settings.json'));
  }

  Future<Settings> read() async {
    final json = await _read();
    final notesDir = json['notesDir'];
    return Settings(
      notesDir: notesDir is String && notesDir.isNotEmpty ? notesDir : null,
      defaultColor: NoteColor.parse(json['defaultColor']),
      textSize: TextSize.parse(json['textSize']),
    );
  }

  Future<void> write(Settings settings) async {
    final json = await _read()
      ..['defaultColor'] = settings.defaultColor.name
      ..['textSize'] = settings.textSize.name;
    if (settings.notesDir case final dir?) {
      json['notesDir'] = dir;
    } else {
      json.remove('notesDir');
    }
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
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
