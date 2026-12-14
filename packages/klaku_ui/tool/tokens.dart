// Writes Klaku's tokens out of the design system, for what is not Flutter:
// `tokens/*.tokens.json` (Design Tokens, DTCG 2025.10) for a design tool,
// and klaku.org's `site/src/css/tokens.css`. Run from packages/klaku_ui:
//
//     dart run tool/tokens.dart
//
// test/tokens_test.dart fails when what is written is out of date.
import 'dart:io';

import 'package:klaku_ui/src/tokens/export.dart';

void main() {
  Directory('tokens').createSync();
  for (final MapEntry(key: name, value: json) in designTokenFiles().entries) {
    File('tokens/$name').writeAsStringSync(json);
  }
  File('../../site/src/css/tokens.css').writeAsStringSync(cssTokens());
  stdout.writeln('Wrote tokens/ and site/src/css/tokens.css.');
}
