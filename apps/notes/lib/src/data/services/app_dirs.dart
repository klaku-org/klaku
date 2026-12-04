import 'dart:io';

/// Where the app keeps what is not notes, by the XDG base directory spec, in
/// a folder for the Klaku suite and one in it for this app: settings in
/// `~/.config/klaku/notes`, window layout in `~/.local/state/klaku/notes`.
abstract final class AppDirs {
  static Map<String, String> get _env => Platform.environment;
  static String get _home => _env['HOME'] ?? _env['USERPROFILE'] ?? '.';

  static String get configHome => _env['XDG_CONFIG_HOME'] ?? '$_home/.config';
  static String get stateHome => _env['XDG_STATE_HOME'] ?? '$_home/.local/state';

  static Directory get config => Directory('$configHome/klaku/notes');
  static Directory get state => Directory('$stateHome/klaku/notes');

  /// Where the single-instance socket goes: the user's runtime directory,
  /// which only they can reach, or a folder of their own in the temporary
  /// one where there is none.
  static Directory get runtime => switch (_env['XDG_RUNTIME_DIR']) {
        final dir? => Directory('$dir/klaku'),
        null => Directory('${Directory.systemTemp.path}/klaku-${_env['USER'] ?? 'user'}'),
      };

  /// The desktop's autostart entries, which are named by app id, not kept here.
  static Directory get autostart => Directory('$configHome/autostart');

  /// Moves what earlier versions kept elsewhere to where it is kept now.
  static Future<void> adoptOldLocations() => adoptOld(configHome: configHome, stateHome: stateHome);
}

/// Moves settings and layout from where earlier versions kept them, once:
/// `klaku-notes/` before the suite's folder, and `sticky-notes/notes.json`
/// before the app was named Klaku Notes. Whatever is already in the new
/// place wins, and whatever cannot be moved is left; settings fall back to
/// their defaults and layout is a cache, so nothing here can cost a note.
Future<void> adoptOld({required String configHome, required String stateHome}) async {
  await _move(Directory('$configHome/klaku-notes'), '$configHome/klaku/notes');
  await _move(Directory('$stateHome/klaku-notes'), '$stateHome/klaku/notes');
  await _move(File('$stateHome/sticky-notes/notes.json'), '$stateHome/klaku/notes/notes.json');
}

Future<void> _move(FileSystemEntity old, String current) async {
  if (!await old.exists() || await FileSystemEntity.type(current) != FileSystemEntityType.notFound) return;
  try {
    await Directory(current).parent.create(recursive: true);
    await old.rename(current);
  } on FileSystemException {
    // Left where it was.
  }
}
