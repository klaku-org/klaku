import 'app_dirs.dart';
import 'desktop_entry_autostart.dart';
import 'environment.dart';
import 'local_files.dart';
import 'native_window_platform.dart';
import 'note_files.dart';

/// The desktop environment: settings in `~/.config/klaku/notes` (first migrated
/// from where earlier versions kept them), notes in `~/Notes` or the chosen
/// folder, one window per note, and the login entry.
Future<NotesEnvironment> desktopEnvironment() async {
  await AppDirs.adoptOldLocations();
  return NotesEnvironment(
    settings: LocalFiles.settings(),
    notesIn: (chosen) => LocalFiles.notes(chosen: chosen),
    folderOf: (path) => NoteFiles(fs: LocalFiles.fs, folder: LocalFiles.fs.file(path).parent.path),
    windows: nativeWindowPlatform(),
    autostart: DesktopEntryAutostart.locate(),
  );
}
