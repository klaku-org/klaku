import 'autostart.dart';
import 'note_files.dart';
import 'settings_file.dart';
import 'window_platform.dart';

/// Everything the desktop app runs over that differs by platform: where the
/// settings and the notes are kept, where its windows come from, and the
/// login entry. Each platform makes its own in one place: the desktop's in
/// `native_environment.dart`, the web demo's in `main_web.dart`. A service
/// added here is one every platform has to say how it gives.
///
/// On a phone the app is pages, not windows, kept in shared storage it
/// asks leave for; `main.dart` makes what it runs over.
class NotesEnvironment {
  const NotesEnvironment({required this.settings, required this.notesIn, required this.windows, this.autostart});

  /// Where the settings are kept.
  final SettingsFile settings;

  /// The notes in the folder the settings name, or, with none, where the
  /// platform keeps them.
  final NoteFiles Function(String? chosen) notesIn;

  final WindowPlatform windows;

  /// The login entry, where there is one: not in the web demo.
  final Autostart? autostart;
}
