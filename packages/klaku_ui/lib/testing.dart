/// For tests, here and in every app: the real fonts, a whole screen as
/// a golden in each scheme, and the rules every app keeps.
library;

import 'package:clock/clock.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

export 'src/testing/app_rules.dart' show lookOffenders, testAppRules;

/// Loads the fonts a [KTypography] style or a [KIcons] icon names, so
/// goldens show Hanken Grotesk and the icons rather than the test font's
/// boxes. Call it from a package's `test/flutter_test_config.dart`.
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

/// The schemes a screen is drawn in, as the system asks for them.
enum ScreenScheme {
  light(Brightness.light),
  dark(Brightness.dark);

  const ScreenScheme(this.brightness);

  final Brightness brightness;
}

/// When every screen is drawn: a Saturday morning in March.
final screenTime = DateTime(2026, 3, 14, 9, 41);

/// A test of [description] run once for each [ScreenScheme], the system
/// asking for it, as an app following the system draws by. [body] takes
/// its goldens with [expectScreen]. The time stands at [screenTime], so a
/// clock or a date on screen draws the same each run.
void testScreens(String description, Future<void> Function(WidgetTester tester, ScreenScheme scheme) body) {
  for (final scheme in ScreenScheme.values) {
    testWidgets('$description, ${scheme.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = scheme.brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await withClock(Clock.fixed(screenTime), () => body(tester, scheme));
    });
  }
}

/// The whole screen, as `test/screens/<name>_<scheme>.png`.
///
/// Every app keeps one of each of its screens: a change to the design
/// system shows in them, as it shows in the design system's own goldens.
Future<void> expectScreen(WidgetTester tester, String name, ScreenScheme scheme) async {
  await tester.pumpAndSettle();
  await expectLater(find.byType(WidgetsApp).first, matchesGoldenFile('screens/${name}_${scheme.name}.png'));
}
