import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/src/tokens/export.dart';

/// The tokens written out for what is not Flutter (a design tool,
/// klaku.org) are the design system's own: `dart run tool/tokens.dart`
/// after a change to them.
void main() {
  test('the Design Tokens files are up to date', () {
    for (final MapEntry(key: name, value: json) in designTokenFiles().entries) {
      expect(File('tokens/$name').readAsStringSync(), json, reason: 'run dart run tool/tokens.dart');
    }
  });

  test("klaku.org's colours are up to date", () {
    expect(
      File('../../site/src/css/tokens.css').readAsStringSync(),
      cssTokens(),
      reason: 'run dart run tool/tokens.dart',
    );
  });

  test('the tokens are plain Dart, to be written out without Flutter', () {
    for (final file in Directory('lib/src/tokens').listSync().whereType<File>()) {
      for (final line in file.readAsLinesSync().where((l) => l.startsWith('import '))) {
        expect(line, isNot(contains('package:flutter')), reason: file.path);
        expect(line, isNot(contains("'dart:ui'")), reason: file.path);
      }
    }
  });
}
