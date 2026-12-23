/// Test helpers for this package and every app: real fonts, full-screen goldens
/// in each scheme, and the rules every app follows.
library;

import 'package:clock/clock.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

export 'src/testing/app_rules.dart' show lookOffenders, testAppRules, wordOffenders;
export 'src/testing/strings.dart' show testStrings;

/// Loads the fonts used by [KTypography] styles and [KIcons], so goldens show
/// Hanken Grotesk and real icons instead of the test font's boxes. Call it from
/// a package's `test/flutter_test_config.dart`.
Future<void> loadKlakuFonts() async {
  // From the test's asset bundle, which holds every package's fonts.
  Future<ByteData> bytes(String path) => rootBundle.load('packages/klaku_ui/$path');
  final text = FontLoader('packages/klaku_ui/Hanken Grotesk');
  for (final weight in [300, 400, 500, 600, 700]) {
    text.addFont(bytes('assets/fonts/HankenGrotesk-$weight.ttf'));
    text.addFont(bytes('assets/fonts/HankenGrotesk-$weight-Italic.ttf'));
  }
  await text.load();
  await (FontLoader('packages/klaku_ui/Geist Mono')..addFont(bytes('assets/fonts/GeistMono-Variable.ttf'))).load();
  await (FontLoader('packages/klaku_ui/Lucide')..addFont(bytes('assets/icons/lucide.ttf'))).load();
}

/// The schemes a screen is drawn in, as requested by the system.
enum ScreenScheme {
  light(Brightness.light),
  dark(Brightness.dark);

  const ScreenScheme(this.brightness);

  final Brightness brightness;
}

/// The fixed time for screen goldens: a Saturday morning in March.
final screenTime = DateTime(2026, 3, 14, 9, 41);

/// Defines a test named [description] that runs once per [ScreenScheme], with
/// the system requesting that scheme, as apps that follow the system draw with.
/// [body] takes goldens with [expectScreen]. The clock is fixed at
/// [screenTime], so on-screen times and dates are stable between runs.
void testScreens(String description, Future<void> Function(WidgetTester tester, ScreenScheme scheme) body) {
  for (final scheme in ScreenScheme.values) {
    testWidgets('$description, ${scheme.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = scheme.brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await withClock(Clock.fixed(screenTime), () => body(tester, scheme));
    });
  }
}

/// Compares the whole screen to the golden `test/screens/<name>_<scheme>.png`.
///
/// Every app keeps a golden of each of its screens, so design system changes
/// show up in them as they do in the design system's own goldens.
Future<void> expectScreen(WidgetTester tester, String name, ScreenScheme scheme) async {
  await tester.pumpAndSettle();
  await expectLater(find.byType(WidgetsApp).first, matchesGoldenFile('screens/${name}_${scheme.name}.png'));
}
