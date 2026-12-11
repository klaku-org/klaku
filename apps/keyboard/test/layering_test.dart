import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The platform stays in the services and `main.dart`: above them, the
/// keyboard runs the same in Android's keyboard window and on the desktop,
/// typing into a field in the page, and is tested so.
void main() {
  const platformOnly = ["'dart:io'", "'dart:ffi'", "'package:file/local.dart'"];

  test('nothing above the services imports the platform', () {
    final offenders = [
      for (final dir in ['domain', 'ui'])
        for (final file in Directory('lib/src/$dir').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
          for (final line in file.readAsLinesSync())
            if ((line.startsWith('import ') || line.startsWith('export ')) && platformOnly.any(line.contains)) '${file.path}: $line',
    ];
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
