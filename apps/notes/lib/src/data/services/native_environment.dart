import 'app_dirs.dart';
import 'desktop_entry_autostart.dart';
import 'environment.dart';
import 'local_files.dart';
import 'native_window_platform.dart';

/// The desktop's: settings in `~/.config/klaku/notes`, moved there first
/// from where earlier versions kept them; the notes in `~/Notes` or the
/// folder chosen; a window per note; and the login entry.
Future<NotesEnvironment> desktopEnvironment() async {
  await AppDirs.adoptOldLocations();
  return NotesEnvironment(
    settings: LocalFiles.settings(),
    notesIn: (chosen) => LocalFiles.notes(chosen: chosen),
    windows: nativeWindowPlatform(),
    autostart: DesktopEntryAutostart.locate(),
  );
}
