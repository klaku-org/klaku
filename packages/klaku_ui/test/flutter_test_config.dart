import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/testing.dart';

/// Loads the package's fonts, so goldens show Hanken Grotesk and real icons
/// instead of the test font's boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadKlakuFonts();
  await testMain();
}
