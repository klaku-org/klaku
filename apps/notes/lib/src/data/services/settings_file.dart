import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;

import '../../domain/note_color.dart';
import '../../domain/settings.dart';

/// The app's settings, in `settings.json` in the config folder on the
/// desktop. A value this version cannot read is that setting's default, and
/// keys it does not know are kept for the version that does.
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
