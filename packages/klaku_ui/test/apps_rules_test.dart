import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/testing.dart';

/// Applies the look rule that each app's `testAppRules` enforces to
/// klaku_window as well, since it draws inside every app.
void main() {
  test('klaku_window chooses meaning, never looks', () {
    expect(lookOffenders(Directory('../klaku_window/lib')), isEmpty);
  });
}
