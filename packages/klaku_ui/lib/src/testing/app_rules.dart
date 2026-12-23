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
/// - UI code writes no words: a word a person reads or hears is a message in
///   the app's ARB files. A line that must write one says why with a
///   `// klaku:` comment.
/// - Only the services (`lib/src/data/services/`) and the views ask which
///   platform this is (`defaultTargetPlatform`, `kIsWeb`, `Platform.`): the
///   platform chooses the services, and a view may lay itself out for it.
/// - No platform channel is written by hand: Pigeon generates them.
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

  test('UI code writes no words', () {
    expect(wordOffenders(Directory('lib/src/ui')), isEmpty);
  });

  test('only the services and the views ask which platform this is', () {
    expect([
      for (final file in _dartFiles(['lib']))
        if (!_generated(file.path) && !file.path.contains('/data/services/') && !file.path.endsWith('_view.dart'))
          for (final (i, line) in file.readAsLinesSync().indexed)
            if (_platformCheck.hasMatch(line) && !line.trimLeft().startsWith('//')) '${file.path}:${i + 1} $line',
    ], isEmpty);
  });

  test('no platform channel is written by hand', () {
    expect([
      for (final file in _dartFiles(['lib']))
        if (!_generated(file.path))
          for (final (i, line) in file.readAsLinesSync().indexed)
            if (_channel.hasMatch(line)) '${file.path}:${i + 1} $line',
    ], isEmpty);
  });
}

final _platformCheck = RegExp(r'\b(defaultTargetPlatform|kIsWeb)\b|\bPlatform\.');
final _channel = RegExp(r'\b(Method|Event|BasicMessage)Channel\(');

/// Whether [path] is a generated file: what Pigeon or gen-l10n wrote.
bool _generated(String path) => path.endsWith('.g.dart') || path.contains('/l10n/generated/');

/// A string literal passed where a person reads or hears it.
final _shownWords = RegExp(
  r"(?:Text\(|\b(?:label|title|message|placeholder|semanticLabel|tooltip|help|question|confirmLabel|reason|action|body|hint|disabledReason): )'([^']*)'",
);

/// Lines in [root]'s code that write words a person reads or hears, rather
/// than taking them from the app's ARB files. See [testAppRules].
List<String> wordOffenders(Directory root) {
  final offenders = <String>[];
  for (final file in _dartFiles([root.path])) {
    final lines = file.readAsLinesSync();
    for (final (i, line) in lines.indexed) {
      final excused = line.contains('// klaku:') || (i > 0 && lines[i - 1].contains('// klaku:'));
      if (excused || line.trimLeft().startsWith('//')) continue;
      for (final match in _shownWords.allMatches(line)) {
        // What is left once the values put in it are taken out.
        final words = match[1]!.replaceAll(RegExp(r'\$\{[^}]*\}|\$\w+'), '');
        if (RegExp(r'\p{L}', unicode: true).hasMatch(words)) {
          offenders.add('${file.path}:${i + 1} writes words: put them in the app\'s ARB files\n    ${line.trim()}');
        }
      }
    }
  }
  return offenders;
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
    if (path.contains('/data/') || path.contains('/domain/') || _generated(path)) continue;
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
