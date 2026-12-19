import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart' show JsonFile;

import '../../domain/settings.dart';

/// Files' settings, stored in `settings.json` in `~/.config/klaku/files` on the
/// desktop. Values this version can't parse fall back to their defaults, and
/// unknown keys are preserved for versions that understand them.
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
