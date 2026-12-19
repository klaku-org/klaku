import 'package:klaku_window/klaku_window.dart' show WindowPlatform;

import 'autostart.dart';
import 'note_files.dart';
import 'settings_file.dart';

/// Everything the desktop app depends on that differs by platform: where
/// settings and notes are stored, where windows come from, and the login entry.
/// Each platform builds its environment in one place: the desktop's in
/// `native_environment.dart`, the web demo's in `sample_notes.dart`, its
/// windows a hosting shell's. Adding a service here means every platform
/// must provide it.
///
/// On a phone the app uses pages rather than windows, and stores notes in
/// shared storage it requests access to; `main.dart` builds what it needs
/// there.
class NotesEnvironment {
  const NotesEnvironment({
    required this.settings,
    required this.notesIn,
    required this.folderOf,
    required this.windows,
    this.autostart,
  });

  final SettingsFile settings;

  /// The notes in the folder chosen in settings, or in the platform's default
  /// folder when [chosen] is null.
  final NoteFiles Function(String? chosen) notesIn;

  /// The notes in the folder of the file at a path, for a note opened from
  /// another folder than the notes folder, as Files opens one. They keep no
  /// windows' layout.
  final NoteFiles Function(String path) folderOf;

  final WindowPlatform windows;

  /// The login entry, where supported (not in the web demo).
  final Autostart? autostart;
}
