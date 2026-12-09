import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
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

  // It runs the same on the desktop, the phone and the web, which compiles
  // `dart:io` and fails only when it is called.
  test('nothing imports the platform', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') && ["'dart:io'", "'dart:ffi'"].any(line.contains)) '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });
}
