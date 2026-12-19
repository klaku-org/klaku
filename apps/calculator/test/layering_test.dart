import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // The look is the design system's, klaku_ui; Material or Cupertino here
  // would be a second look, and a second set of fonts in the app.
  test('nothing imports Material or Cupertino', () {
    final offenders = [
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') &&
              [
                'package:flutter/material.dart',
                'package:flutter/cupertino.dart',
                'package:material_ui',
                'package:cupertino_ui',
              ].any(line.contains))
            '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });

  // It runs the same on the desktop, the phone and the web, which compiles
  // `dart:io` and fails only when it is called.
  test('nothing imports the platform', () {
    final offenders = [
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') && ["'dart:io'", "'dart:ffi'"].any(line.contains)) '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });

  // The views draw from values given them, so the Widgetbook can show each
  // state of a screen: nothing they reach holds or fetches what they show.
  test('views reach no view model, repository or service', () {
    expect(viewOffenders(), isEmpty);
  });
}

/// What `lib/views.dart` reaches, by its imports and theirs, that a view
/// should not: a view model, a page over one, the data layer, the platform.
List<String> viewOffenders() {
  final seen = <String>{};
  final offenders = <String>[];
  void visit(File file) {
    if (!seen.add(file.absolute.path)) return;
    for (final line in file.readAsLinesSync()) {
      final match = RegExp(r"""^(?:import|export) '([^:']+)'""").firstMatch(line);
      if (match == null) {
        if (line.startsWith('import ') && ["'dart:io'", "'dart:ffi'", "'package:file/local.dart'"].any(line.contains)) {
          offenders.add('${file.path}: $line');
        }
        continue;
      }
      final target = File.fromUri(file.absolute.uri.resolve(match[1]!));
      final path = target.path;
      if (path.contains('/data/') || path.endsWith('_view_model.dart') || path.endsWith('_page.dart')) {
        offenders.add('${file.path}: $line');
      } else {
        visit(target);
      }
    }
  }

  visit(File('lib/views.dart'));
  return offenders;
}
