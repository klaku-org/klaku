import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What every app keeps to: it chooses what things are for, and the design
/// system how they look. A colour, a font size or a duration written into
/// an app is a token missing, or a look the design system should have.
///
/// A line that must, says why on it or the line above, with `// klaku:`,
/// as a desktop's wallpaper does. The rules hold for what draws: an app's
/// `data/` and `domain/`, which keep time for other reasons, are left out.
void main() {
  final rules = <String, RegExp>{
    'imports Material or Cupertino, which nothing in Klaku does': RegExp(
      r'''package:flutter/(material|cupertino)\.dart|package:(material|cupertino)_ui''',
    ),
    'writes a colour: take a role from KlakuTheme.of(context).colors, or a tone': RegExp(r'Color\(0x(?!00000000\))'),
    'writes a font size: take a style from the typography': RegExp(r'fontSize: [0-9]'),
    'writes a duration: take one from KMotion': RegExp(r'Duration\((milliseconds|seconds): [0-9]'),
  };

  test('apps choose meaning, never looks', () {
    final roots = [
      for (final app in Directory('../../apps').listSync().whereType<Directory>()) Directory('${app.path}/lib'),
      Directory('../klaku_window/lib'),
    ].where((d) => d.existsSync());
    final broken = <String>[];
    for (final root in roots) {
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        final path = file.path;
        if (!path.endsWith('.dart') ||
            path.contains('/data/') ||
            path.contains('/domain/') ||
            path.endsWith('.g.dart')) {
          continue;
        }
        final lines = file.readAsLinesSync();
        for (final (i, line) in lines.indexed) {
          final excused = line.contains('// klaku:') || (i > 0 && lines[i - 1].contains('// klaku:'));
          if (excused || line.trimLeft().startsWith('//')) continue;
          for (final MapEntry(key: why, value: rule) in rules.entries) {
            if (rule.hasMatch(line)) broken.add('${path.replaceFirst('../../', '')}:${i + 1} $why\n    ${line.trim()}');
          }
        }
      }
    }
    expect(broken, isEmpty, reason: broken.join('\n'));
  });
}
