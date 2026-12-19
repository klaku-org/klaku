import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/testing.dart';

/// The rule each app's own `testAppRules` holds it to, held here for
/// klaku_window, which draws inside every app.
void main() {
  test('klaku_window chooses meaning, never looks', () {
    expect(lookOffenders(Directory('../klaku_window/lib')), isEmpty);
  });
}
