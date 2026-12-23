import 'prefs.dart';

/// Klaku's own settings, shared by every Klaku app: how the person wants Klaku
/// to look beyond what the system says. Kept in `klaku/settings.json` in the
/// platform's shared config folder (`AppFolders.configRoot`): `~/.config` on
/// Linux, the app's private files on Android, where each app keeps its own
/// copy. Read through `KlakuPlatform.settings`.
///
/// {@category Settings}
abstract final class KlakuPrefs {
  /// Maps to the design system's `KTransparency`.
  static const transparency = BoolPref(
    'transparency',
    true,
    description: 'Whether surfaces may be frosted, with the wallpaper showing through.',
  );

  static const all = [transparency];
}
