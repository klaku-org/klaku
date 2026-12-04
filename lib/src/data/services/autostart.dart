import 'dart:io';

/// Whether the app starts when its user logs in: an entry in
/// `$XDG_CONFIG_HOME/autostart`, which every freedesktop desktop reads.
///
/// The entry is the truth, not a setting kept beside it, so one removed by
/// hand or by the desktop's own startup settings reads as off here too.
class Autostart {
  Autostart(this.entry, {required this.executable});

  final File entry;

  /// The program the entry starts: this one, wherever it is installed.
  final String executable;

  static Autostart locate() {
    final env = Platform.environment;
    final home = env['HOME'] ?? '.';
    final config = env['XDG_CONFIG_HOME'] ?? '$home/.config';
    return Autostart(File('$config/autostart/org.klaku.notes.desktop'), executable: Platform.resolvedExecutable);
  }

  /// What the entry passes: reopen the notes left open, and nothing more.
  static const argument = '--restore';

  bool get isEnabled => entry.existsSync();

  Future<void> setEnabled(bool enabled) async {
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
Icon=org.klaku.notes
Terminal=false
X-GNOME-Autostart-enabled=true
''');
  }
}
