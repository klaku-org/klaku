import 'dart:convert';
import 'dart:io';

/// The app's settings, in `$XDG_CONFIG_HOME/klaku-notes/settings.json`: for
/// now, only which folder the notes are in.
///
/// Read leniently, like the layout: a missing or broken file is no settings,
/// and the defaults apply.
class SettingsFile {
  SettingsFile(this.file);

  final File file;

  static SettingsFile locate() {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    final config = env['XDG_CONFIG_HOME'] ?? '$home/.config';
    return SettingsFile(File('$config/klaku-notes/settings.json'));
  }

  /// The folder chosen for the notes, or null for the default.
  Future<Directory?> notesDir() async {
    final path = (await _read())['notesDir'];
    return path is String && path.isNotEmpty ? Directory(path) : null;
  }

  Future<void> setNotesDir(Directory dir) async {
    final settings = await _read();
    settings['notesDir'] = dir.absolute.path;
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(settings), flush: true);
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
