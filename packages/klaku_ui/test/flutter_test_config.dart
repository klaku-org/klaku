import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the package's fonts, so goldens show Hanken Grotesk and the icons
/// rather than the test font's boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadKlakuFonts(packageRoot: '.');
  await testMain();
}

/// The fonts as a [KTypography] style or a [KIcons] icon names them.
/// [packageRoot] is this package's folder from where the tests run.
Future<void> loadKlakuFonts({required String packageRoot}) async {
  ByteData bytes(String path) => ByteData.sublistView(File('$packageRoot/$path').readAsBytesSync());
  final text = FontLoader('packages/klaku_ui/Hanken Grotesk');
  for (final weight in [300, 400, 500, 600, 700]) {
    text.addFont(Future.value(bytes('assets/fonts/HankenGrotesk-$weight.ttf')));
    text.addFont(Future.value(bytes('assets/fonts/HankenGrotesk-$weight-Italic.ttf')));
  }
  await text.load();
  await (FontLoader('packages/klaku_ui/Lucide')..addFont(Future.value(bytes('assets/icons/lucide.ttf')))).load();
}
