import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;

import '../../domain/note_color.dart';
import '../../domain/settings.dart';

/// The app's settings, stored in `settings.json` in the desktop config folder.
/// Values this version can't parse fall back to their defaults, and unknown
/// keys are preserved for versions that understand them.
class SettingsFile {
  SettingsFile(this.file) : _json = JsonFile(file);

  final File file;
  final JsonFile _json;

  Future<Settings> read() async {
    final json = await _json.readMap();
    final notesDir = json['notesDir'];
    return Settings(
      notesDir: notesDir is String && notesDir.isNotEmpty ? notesDir : null,
      defaultColor: NoteColor.parse(json['defaultColor']),
      textSize: TextSize.parse(json['textSize']),
    );
  }

  Future<void> write(Settings settings) async {
    final json = await _json.readMap()
      ..['defaultColor'] = settings.defaultColor.name
      ..['textSize'] = settings.textSize.name;
    if (settings.notesDir case final dir?) {
      json['notesDir'] = dir;
    } else {
      json.remove('notesDir');
    }
    await _json.write(json);
  }
}
