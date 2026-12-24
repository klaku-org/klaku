// Writes Klaku's tokens out of the design system, for what is not Flutter:
// `tokens/*.tokens.json` (Design Tokens, DTCG 2025.10) for a design tool,
// and the same CSS for klaku.org (`site/src/css/tokens.css`) and for the
// page the web desktop loads in (`apps/desktop/web/tokens.css`). Run from
// packages/klaku_ui:
//
//     dart run tool/tokens.dart
//
// test/tokens_test.dart fails when what is written is out of date.
import 'dart:io';

import 'package:klaku_ui/src/tokens/export.dart';

/// Where the CSS tokens are written, from packages/klaku_ui.
const cssTokenFiles = ['../../site/src/css/tokens.css', '../../apps/desktop/web/tokens.css'];

void main() {
  Directory('tokens').createSync();
  for (final MapEntry(key: name, value: json) in designTokenFiles().entries) {
    File('tokens/$name').writeAsStringSync(json);
  }
  for (final path in cssTokenFiles) {
    File(path).writeAsStringSync(cssTokens());
  }
  stdout.writeln('Wrote tokens/, ${cssTokenFiles.join(' and ')}.');
}
