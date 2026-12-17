import 'dart:convert';

/// A `.desktop` file, as the freedesktop.org Desktop Entry spec has it:
/// the app it names, its icon and how it is started. What a desktop keeps
/// an app on it as, and Files shows as the app's tile. One file can start
/// the app on Linux, by `Exec=`, and on Android, by `X-Klaku-Android=`.
class DesktopFile {
  const DesktopFile({required this.name, this.icon, this.exec, this.android, this.hidden = false});

  /// An Android app's, as pinning it to home writes it: its name and the
  /// [component] that starts it.
  const DesktopFile.forAndroid({required this.name, required String component})
      : android = component,
        icon = null,
        exec = null,
        hidden = false;

  /// What it is called: `Name=`, not localized.
  final String name;

  /// Its icon's name in the icon theme, or a path: `Icon=`.
  final String? icon;

  /// The command it runs: `Exec=`, its field codes and all.
  final String? exec;

  /// The Android app it starts, by its activity's component name
  /// (`com.example/.MainActivity`): `X-Klaku-Android=`, Klaku's own key.
  final String? android;

  /// Whether it is not to be shown: `Hidden=true` or `NoDisplay=true`.
  final bool hidden;

  /// [text] read as a desktop entry; null where it is not one, or names
  /// nothing.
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

  /// It as a file's text: what pinning an app to home writes.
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

  /// [exec] as words to run, its field codes taken out (`%f`, `%U`, …) and
  /// its quoting undone, as the spec says; null where there is none.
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
