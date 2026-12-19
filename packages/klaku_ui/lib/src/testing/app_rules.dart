import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Imports only the services layer and `main.dart` may use. Code above the
/// services runs the same on desktop, phone and web, and the web build won't
/// catch a violation, since `dart:io` compiles there and only fails when
/// called.
const _platform = ['dart:io', 'dart:ffi', 'package:file/local.dart', 'package:flutter/src/widgets/_window'];

/// Defines the rules every app follows, as tests, to be run from the app's
/// folder:
///
/// - Nothing in [platformFree] (folders and files under `lib/`) imports
///   platform libraries.
/// - Nothing imports Material or Cupertino: the look comes from the design
///   system, and either would add a second look with a second set of fonts.
/// - Nothing reachable from `lib/views.dart` is a view model, a page, the data
///   layer or a platform library, so the Widgetbook can draw every view from
///   plain values.
/// - UI code chooses meaning, never looks: no hard-coded colors, font sizes or
///   durations, which mean a token is missing or a style belongs in the design
///   system. A line that needs one must explain why with a `// klaku:` comment
///   on it or the line above. `data/` and `domain/` are exempt, since they use
///   time for other reasons.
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

/// Lines in [root]'s code that hard-code a look that should come from the
/// design system. See [testAppRules].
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

/// The Dart files at [paths], each a file or a folder searched recursively.
/// Missing paths yield nothing.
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

/// The URIs [file] imports and exports, including directives split across
/// lines.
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
