import 'dart:io';

import 'app_dirs.dart';
import 'autostart.dart';

export 'autostart.dart';

/// Starting at login through an entry in `$XDG_CONFIG_HOME/autostart`, which
/// every freedesktop desktop reads.
///
/// The entry itself is the source of truth, not a separate setting, so an entry
/// removed by hand or through the desktop's startup settings reads as disabled
/// here too.
class DesktopEntryAutostart implements Autostart {
  DesktopEntryAutostart(this.entry, {required this.executable});

  final File entry;

  /// Where the entry lived before the app id became `org.klaku.Notes`.
  File get _oldEntry => File('${entry.parent.path}/org.klaku.notes.desktop');

  /// The program the entry starts: this executable, wherever it's installed.
  final String executable;

  static DesktopEntryAutostart locate() => DesktopEntryAutostart(
    File('${AppDirs.autostart.path}/org.klaku.Notes.desktop'),
    executable: Platform.resolvedExecutable,
  );

  @override
  bool get isEnabled => entry.existsSync() || _oldEntry.existsSync();

  @override
  Future<void> setEnabled(bool enabled) async {
    try {
      await _setEnabled(enabled);
    } on FileSystemException {
      // The entry is read back, so isEnabled shows what is really so.
    }
  }

  Future<void> _setEnabled(bool enabled) async {
    if (await _oldEntry.exists()) await _oldEntry.delete();
    if (!enabled) {
      if (await entry.exists()) await entry.delete();
      return;
    }
    await entry.parent.create(recursive: true);
    // Quoted, as the desktop entry spec has it, for a path with spaces.
    final exec = '"${executable.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" ${Autostart.argument}';
    await entry.writeAsString('''
[Desktop Entry]
Type=Application
Name=Klaku Notes
Comment=Reopen the sticky notes left open
Exec=$exec
Icon=org.klaku.Notes
Terminal=false
X-GNOME-Autostart-enabled=true
''');
  }
}
