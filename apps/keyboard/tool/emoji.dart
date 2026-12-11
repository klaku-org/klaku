// The emoji the keyboard offers, `assets/emoji/emoji.txt`, made from
// Unicode's list of them (the Unicode License, as LICENSE-emoji.txt beside
// it says):
//
//   curl -sSL https://unicode.org/Public/emoji/latest/emoji-test.txt > emoji-test.txt
//   dart run tool/emoji.dart emoji-test.txt > assets/emoji/emoji.txt
//
// A group is a line `#<tab>Smileys & Emotion`; an emoji a line of itself,
// the version of Unicode's emoji it came in, its name, and, where it has
// them, its five skin tones, each with its version:
//
//   👋<tab>0.6<tab>waving hand<tab>👋🏻 1.0,👋🏼 1.0,👋🏽 1.0,👋🏾 1.0,👋🏿 1.0
//
// Only emoji fully qualified, as a keyboard types them; not the parts they
// are made of (the Component group), nor two people of two tones.
import 'dart:io';

final _line = RegExp(r'^[0-9A-F ]+; fully-qualified\s+# (\S+) E(\d+\.\d+) (.+)$');
final _tone = RegExp(r'(: |, )(light|medium-light|medium|medium-dark|dark) skin tone$');

void main(List<String> args) {
  final out = StringBuffer();
  String? group;
  // The emoji of the group being read, by name, and their tones.
  final emoji = <String, (String, String)>{};
  final tones = <String, List<String>>{};

  void flush() {
    if (group == null || group == 'Component') return;
    out.writeln('#\t$group');
    for (final MapEntry(key: name, value: (text, version)) in emoji.entries) {
      final its = tones[name];
      out.writeln([text, version, name, if (its != null && its.length == 5) its.join(',')].join('\t'));
    }
  }

  for (final line in File(args.single).readAsLinesSync()) {
    if (line.startsWith('# group: ')) {
      flush();
      group = line.substring('# group: '.length);
      emoji.clear();
      tones.clear();
      continue;
    }
    final match = _line.firstMatch(line);
    if (match == null) continue;
    final (text, version, name) = (match[1]!, match[2]!, match[3]!);
    if (_tone.firstMatch(name) case final tone?) {
      final base = name.substring(0, tone.start);
      // Two tones, two people: only those of one tone are offered.
      if (_tone.hasMatch(base) || base.contains('skin tone')) continue;
      (tones[base] ??= []).add('$text $version');
    } else {
      emoji[name] = (text, version);
    }
  }
  flush();
  stdout.write(out);
}
