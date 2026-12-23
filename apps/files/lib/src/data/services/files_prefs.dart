import 'package:klaku_app/klaku_app.dart';

import '../../domain/look.dart';

/// Files' settings, in `settings.json` in the platform's folder for Files.
abstract final class FilesPrefs {
  static const kept = StringsPref(
    'kept',
    description: 'Folders added to the sidebar, by path, in the order they were added.',
  );

  static const look = ChoicePref(
    'look',
    FolderLook.values,
    FolderLook.list,
    description: 'Whether folders show as a list or as tiles.',
  );

  static const all = [kept, look];

  /// The settings in [platform]'s folder for Files.
  static Prefs of(KlakuPlatform platform) => Prefs(JsonFile(platform.folders.config.childFile('settings.json')), all);
}
