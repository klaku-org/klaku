import 'dart:convert';

/// A `.desktop` file per the freedesktop.org Desktop Entry spec: the app it
/// names, its icon and how to launch it. This is how a desktop stores an app
/// shortcut, and Files shows it as the app's tile. One file can launch the app
/// on Linux (`Exec=`) and on Android (`X-Klaku-Android=`).
class DesktopFile {
  const DesktopFile({required this.name, this.icon, this.exec, this.android, this.hidden = false});

  /// An Android app's entry, as written when it's pinned to home: its name and
  /// the [component] that launches it.
  const DesktopFile.forAndroid({required this.name, required String component})
    : android = component,
      icon = null,
      exec = null,
      hidden = false;

  /// The app's name: `Name=`, unlocalized.
  final String name;

  /// The icon's name in the icon theme, or a path: `Icon=`.
  final String? icon;

  /// The command to run: `Exec=`, including field codes.
  final String? exec;

  /// The Android app to launch, by activity component name
  /// (`com.example/.MainActivity`): `X-Klaku-Android=`, a Klaku-specific key.
  final String? android;

  /// Whether the entry should be hidden: `Hidden=true` or `NoDisplay=true`.
  final bool hidden;

  /// Parses [text] as a desktop entry. Returns null if it isn't one, or has no
  /// name.
  static DesktopFile? parse(String text) {
    final keys = <String, String>{};
    var inEntry = false;
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (line.startsWith('[')) {
        inEntry = line == '[Desktop Entry]';
        continue;
      }
      if (!inEntry) continue;
      final eq = line.indexOf('=');
      if (eq <= 0) continue;
      keys.putIfAbsent(line.substring(0, eq).trim(), () => line.substring(eq + 1).trim());
    }
    final name = keys['Name'];
    if (name == null || name.isEmpty) return null;
    return DesktopFile(
      name: name,
      icon: keys['Icon'],
      exec: keys['Exec'],
      android: keys['X-Klaku-Android'],
      hidden: keys['Hidden'] == 'true' || keys['NoDisplay'] == 'true',
    );
  }

  /// The entry as file contents, as written when pinning an app to home.
  String get text => [
    '[Desktop Entry]',
    'Type=Application',
    'Name=$name',
    if (icon case final icon?) 'Icon=$icon',
    if (exec case final exec?) 'Exec=$exec',
    if (hidden) 'NoDisplay=true',
    if (android case final android?) 'X-Klaku-Android=$android',
    '',
  ].join('\n');

  /// [exec] split into arguments, with field codes (`%f`, `%U`, …) removed and
  /// quoting undone per the spec. Null if there is no command.
  List<String>? get command {
    final exec = this.exec;
    if (exec == null || exec.isEmpty) return null;
    final words = <String>[];
    final word = StringBuffer();
    var quoted = false;
    var any = false;
    for (var i = 0; i < exec.length; i++) {
      final c = exec[i];
      if (quoted) {
        if (c == '\\' && i + 1 < exec.length) {
          word.write(exec[++i]);
        } else if (c == '"') {
          quoted = false;
        } else {
          word.write(c);
        }
      } else if (c == '"') {
        quoted = true;
        any = true;
      } else if (c == ' ') {
        if (word.isNotEmpty || any) words.add(word.toString());
        word.clear();
        any = false;
      } else {
        word.write(c);
      }
    }
    if (word.isNotEmpty || any) words.add(word.toString());
    final run = [
      for (final w in words)
        if (!RegExp(r'^%[a-zA-Z]$').hasMatch(w)) w.replaceAll('%%', '%'),
    ];
    return run.isEmpty ? null : run;
  }
}
