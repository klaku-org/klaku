import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;

import '../../domain/settings.dart';

/// Files' settings, in `settings.json` in `~/.config/klaku/files` on the
/// desktop. A value this version cannot read is that setting's default, and
/// keys it does not know are kept for the version that does.
class SettingsFile {
  SettingsFile(this.file) : _json = JsonFile(file);

  final File file;
  final JsonFile _json;

  Future<FilesSettings> read() async {
    final json = await _json.readMap();
    return FilesSettings(
      kept: [
        if (json['kept'] case final List<Object?> kept)
          for (final path in kept)
            if (path is String && path.isNotEmpty) path,
      ],
      tiles: json['look'] == 'tiles',
    );
  }

  Future<void> write(FilesSettings settings) =>
      _json.merge({'kept': settings.kept, 'look': settings.tiles ? 'tiles' : 'list'});
}
