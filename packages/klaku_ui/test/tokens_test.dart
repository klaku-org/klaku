import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/src/tokens/export.dart';

import '../tool/tokens.dart' show cssTokenFiles;

/// Checks that the exported tokens (for design tools, klaku.org and the web
/// desktop's page) match the design system's. Run `dart run tool/tokens.dart`
/// after changing them.
void main() {
  test('the Design Tokens files are up to date', () {
    for (final MapEntry(key: name, value: json) in designTokenFiles().entries) {
      expect(File('tokens/$name').readAsStringSync(), json, reason: 'run dart run tool/tokens.dart');
    }
  });

  for (final path in cssTokenFiles) {
    test('$path is up to date', () {
      expect(File(path).readAsStringSync(), cssTokens(), reason: 'run dart run tool/tokens.dart');
    });
  }

  test('the tokens are plain Dart, to be written out without Flutter', () {
    for (final file in Directory('lib/src/tokens').listSync().whereType<File>()) {
      for (final line in file.readAsLinesSync().where((l) => l.startsWith('import '))) {
        expect(line, isNot(contains('package:flutter')), reason: file.path);
        expect(line, isNot(contains("'dart:ui'")), reason: file.path);
      }
    }
  });
}
