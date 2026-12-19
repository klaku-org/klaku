import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What only the services and `main.dart` may import: above them, an app
/// runs the same on the desktop, the phone and the web, and the web build
/// does not catch a slip, since `dart:io` compiles there and fails only
/// when it is called.
const _platform = ['dart:io', 'dart:ffi', 'package:file/local.dart', 'package:flutter/src/widgets/_window'];

/// The rules every app keeps, as tests, run from the app's folder:
///
/// - Nothing in [platformFree] (folders and files under `lib/`) imports the
///   platform.
/// - Nothing imports Material or Cupertino: the look is the design
///   system's, and either would be a second one, with a second set of
///   fonts.
/// - What `lib/views.dart` reaches holds no view model, page, data layer or
///   platform, so the Widgetbook can draw each view from values alone.
/// - What draws chooses meaning, never looks: no colour, font size or
///   duration written in, where a token is missing or a look belongs in
///   the design system. A line that must says why with `// klaku:`, on it
///   or the line above. `data/` and `domain/` keep time for other reasons,
///   and are left out.
void testAppRules({required List<String> platformFree}) {
  test('nothing above the services imports the platform', () {
    expect([
      for (final file in _dartFiles(platformFree))
        for (final uri in _imports(file))
          if (_platform.any(uri.startsWith)) '${file.path}: $uri',
    ], isEmpty);
  });

  test('nothing imports Material or Cupertino', () {
    expect([
      for (final file in _dartFiles(['lib']))
        for (final uri in _imports(file))
          if (_lookOfItsOwn.hasMatch(uri)) '${file.path}: $uri',
    ], isEmpty);
  });

  test('views reach no view model, page, data layer or platform', () {
    expect(_viewOffenders(File('lib/views.dart')), isEmpty);
  });

  test('what draws chooses meaning, never looks', () {
    expect(lookOffenders(Directory('lib')), isEmpty);
  });
}

final _lookOfItsOwn = RegExp(r'^package:(flutter/(material|cupertino)\.dart|(material|cupertino)_ui)');

/// A look written into [root]'s code, line by line, where it should come
/// from the design system; see [testAppRules].
List<String> lookOffenders(Directory root) {
  final rules = {
    'writes a colour: take a role from KlakuTheme.of(context).colors, or a tone': RegExp(r'Color\(0x(?!00000000\))'),
    'writes a font size: take a style from the typography': RegExp(r'fontSize: [0-9]'),
    'writes a duration: take one from KMotion': RegExp(r'Duration\((milliseconds|seconds): [0-9]'),
  };
  final offenders = <String>[];
  for (final file in _dartFiles([root.path])) {
    final path = file.path;
    if (path.contains('/data/') || path.contains('/domain/') || path.endsWith('.g.dart')) continue;
    final lines = file.readAsLinesSync();
    for (final (i, line) in lines.indexed) {
      final excused = line.contains('// klaku:') || (i > 0 && lines[i - 1].contains('// klaku:'));
      if (excused || line.trimLeft().startsWith('//')) continue;
      for (final MapEntry(key: why, value: rule) in rules.entries) {
        if (rule.hasMatch(line)) offenders.add('$path:${i + 1} $why\n    ${line.trim()}');
      }
    }
  }
  return offenders;
}

/// The Dart files at [paths]: each a file, or a folder searched through.
/// One that is not there is no files.
Iterable<File> _dartFiles(List<String> paths) sync* {
  for (final path in paths) {
    switch (FileSystemEntity.typeSync(path)) {
      case FileSystemEntityType.file:
        yield File(path);
      case FileSystemEntityType.directory:
        yield* Directory(path).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
      default:
    }
  }
}

/// What [file] imports and exports, by URI, however its directives are
/// broken across lines.
Iterable<String> _imports(File file) => _directive.allMatches(file.readAsStringSync()).map((m) => m[1]!);

final _directive = RegExp(r'''^(?:import|export)\s+'([^']+)'(?:\s+if\s*\([^)]*\)\s*'[^']+')*''', multiLine: true);

List<String> _viewOffenders(File views) {
  final seen = <String>{};
  final offenders = <String>[];
  void visit(File file) {
    if (!seen.add(file.absolute.path)) return;
    for (final uri in _imports(file)) {
      if (_platform.any(uri.startsWith)) {
        offenders.add('${file.path}: $uri');
      } else if (!uri.contains(':')) {
        final target = File.fromUri(file.absolute.uri.resolve(uri));
        final path = target.path;
        if (path.contains('/data/') || path.endsWith('_view_model.dart') || path.endsWith('_page.dart')) {
          offenders.add('${file.path}: $uri');
        } else {
          visit(target);
        }
      }
    }
  }

  visit(views);
  return offenders;
}
