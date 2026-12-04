import 'dart:io';

import 'app_dirs.dart';

/// Whether the app starts when its user logs in: an entry in
/// `$XDG_CONFIG_HOME/autostart`, which every freedesktop desktop reads.
///
/// The entry is the truth, not a setting kept beside it, so one removed by
/// hand or by the desktop's own startup settings reads as off here too.
class Autostart {
  Autostart(this.entry, {required this.executable});

  final File entry;

  /// Where the entry was before the app id was `org.klaku.Notes`.
  File get _oldEntry => File('${entry.parent.path}/org.klaku.notes.desktop');

  /// The program the entry starts: this one, wherever it is installed.
  final String executable;

  static Autostart locate() =>
      Autostart(File('${AppDirs.autostart.path}/org.klaku.Notes.desktop'), executable: Platform.resolvedExecutable);

  /// What the entry passes: reopen the notes left open, and nothing more.
  static const argument = '--restore';

  bool get isEnabled => entry.existsSync() || _oldEntry.existsSync();

  Future<void> setEnabled(bool enabled) async {
    if (await _oldEntry.exists()) await _oldEntry.delete();
    if (!enabled) {
      if (await entry.exists()) await entry.delete();
      return;
    }
    await entry.parent.create(recursive: true);
    // Quoted, as the desktop entry spec has it, for a path with spaces.
    final exec = '"${executable.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" $argument';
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
