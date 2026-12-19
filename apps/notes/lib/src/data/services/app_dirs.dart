import 'dart:io';

/// Where the app stores everything other than notes, per the XDG base directory
/// spec, in a folder for the Klaku suite with a subfolder for this app:
/// settings in `~/.config/klaku/notes`, window layout in
/// `~/.local/state/klaku/notes`.
abstract final class AppDirs {
  static Map<String, String> get _env => Platform.environment;
  static String get _home => _env['HOME'] ?? _env['USERPROFILE'] ?? '.';

  static String get configHome => _env['XDG_CONFIG_HOME'] ?? '$_home/.config';
  static String get stateHome => _env['XDG_STATE_HOME'] ?? '$_home/.local/state';

  static Directory get config => Directory('$configHome/klaku/notes');
  static Directory get state => Directory('$stateHome/klaku/notes');

  /// The folder for the single-instance socket: the user's runtime directory,
  /// which only they can access, or a per-user folder under the temp directory
  /// if there is none.
  static Directory get runtime => switch (_env['XDG_RUNTIME_DIR']) {
    final dir? => Directory('$dir/klaku'),
    null => Directory('${Directory.systemTemp.path}/klaku-${_env['USER'] ?? 'user'}'),
  };

  /// The desktop's autostart folder, where entries are named by app id rather
  /// than stored under this app's folder.
  static Directory get autostart => Directory('$configHome/autostart');

  /// Moves files that earlier versions stored elsewhere to their current
  /// locations.
  static Future<void> adoptOldLocations() => adoptOld(configHome: configHome, stateHome: stateHome);
}

/// Moves settings and layout from where earlier versions kept them, once:
/// `klaku-notes/` from before the suite folder existed, and
/// `sticky-notes/notes.json` from before the app was named Klaku Notes.
/// Anything already in the new location wins, and anything that can't be moved
/// is left. Settings fall back to defaults and layout is a cache, so this can
/// never lose a note.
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
