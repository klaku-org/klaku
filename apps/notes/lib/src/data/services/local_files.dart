import 'dart:io' show Platform;

import 'package:file/local.dart';

import 'app_dirs.dart';
import 'note_files.dart';
import 'settings_file.dart';

/// On-disk storage locations for the desktop and the phone.
abstract final class LocalFiles {
  static const fs = LocalFileSystem();

  /// The default notes folder: `~/Notes`.
  static String get defaultNotesDir {
    final env = Platform.environment;
    return '${env['HOME'] ?? env['USERPROFILE'] ?? '.'}/Notes';
  }

  /// Notes in `$KLAKU_NOTES_DIR`, otherwise [chosen] (from settings), otherwise
  /// [defaultDir]. Their layout goes in [stateDir], one file per notes folder,
  /// so returning to a folder finds its notes where they were left. The
  /// defaults are the desktop's: [defaultNotesDir] and [AppDirs.state].
  static NoteFiles notes({String? chosen, String? defaultDir, String? stateDir}) {
    final fallback = fs.directory(defaultDir ?? defaultNotesDir).absolute.path;
    final folder = fs.directory(Platform.environment['KLAKU_NOTES_DIR'] ?? chosen ?? fallback).absolute.path;
    // The default folder keeps the layout file it has always had.
    final layout = folder == fallback ? 'notes' : 'notes-${folderKey(folder)}';
    return NoteFiles(fs: fs, folder: folder, layoutPath: '${stateDir ?? AppDirs.state.path}/$layout.json');
  }

  /// `settings.json` in [configDir], by default the desktop's [AppDirs.config].
  static SettingsFile settings({String? configDir}) =>
      SettingsFile(fs.file('${configDir ?? AppDirs.config.path}/settings.json'));
}
