import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The platform stays in the services and `main.dart`: above them, code runs
/// the same on the desktop, the phone and the web. The web build does not
/// catch a slip, since `dart:io` compiles there and fails only when called,
/// so this does.
void main() {
  const platformOnly = [
    "'dart:io'",
    "'dart:ffi'",
    "'package:file/local.dart'",
    "'package:flutter/src/widgets/_window",
  ];

  test('nothing above the services imports the platform', () {
    final offenders = <String>[];
    final above = [
      for (final dir in ['domain', 'data/repositories', 'ui', 'desk'])
        ...Directory('lib/src/$dir').listSync(recursive: true).whereType<File>(),
      File('lib/main_web.dart'),
    ];
    for (final file in above.where((f) => f.path.endsWith('.dart'))) {
      for (final line in file.readAsLinesSync()) {
        if ((line.startsWith('import ') || line.startsWith('export ')) && platformOnly.any(line.contains)) {
          offenders.add('${file.path}: $line');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  // The look is the design system's, klaku_ui; Material or Cupertino here
  // would be a second look, and a second set of fonts in the app.
  test('nothing imports Material or Cupertino', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') &&
              ['package:flutter/material.dart', 'package:flutter/cupertino.dart', 'package:material_ui', 'package:cupertino_ui'].any(line.contains))
            '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });
}
