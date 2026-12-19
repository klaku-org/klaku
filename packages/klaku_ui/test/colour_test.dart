import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// WCAG's contrast ratio of [a] over [b], [a] laid on [b] first. Written
/// here again, apart from the tokens' own, so the tokens are checked by
/// something they did not compute.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  }

  final over = luminance(Color.alphaBlend(a, b));
  final under = luminance(b);
  return (max(over, under) + 0.05) / (min(over, under) + 0.05);
}

/// Accents a person might choose: Klaku's, a sweep of hues, and the
/// awkward ones (pure yellow, which white cannot be written on; grey, with
/// no hue; near-black).
final accents = <String, Color?>{
  'klaku': null,
  for (var h = 0; h < 360; h += 30) 'hue $h': HSLColor.fromAHSL(1, h.toDouble(), 0.6, 0.5).toColor(),
  'yellow': const Color(0xFFFFFF00),
  'red': const Color(0xFFFF0000),
  'grey': const Color(0xFF808080),
  'near-black': const Color(0xFF101010),
};

void main() {
  for (final brightness in Brightness.values) {
    for (final level in KContrast.values) {
      final high = level == KContrast.high;
      final text = high ? 7.0 : 4.5;
      final edge = high ? 4.5 : 3.0;

      test(
        'every role reads where it is drawn: ${brightness.name}, ${level.name} contrast, every accent, every tone',
        () {
          final failures = <String>[];
          void need(String what, double ratio, double least) {
            if (ratio < least - 1e-9) failures.add('$what: ${ratio.toStringAsFixed(2)} < $least');
          }

          for (final MapEntry(key: accentName, value: accent) in accents.entries) {
            final scheme = KScheme(brightness: brightness, contrast: level, accent: accent);
            final tones = {
              'page': scheme.page,
              'sunken': scheme.sunken,
              'raised': scheme.raised,
              'inverse': scheme.inverse,
              for (final name in KSwatchName.values) name.name: scheme.swatchTone(name),
            };
            for (final MapEntry(key: toneName, value: tone) in tones.entries) {
              final c = scheme.colorsFor(tone);
              final where = '$accentName, $toneName';
              final grounds = {
                'background': c.background,
                'sunken': c.surfaceSunken,
                'raised': c.surfaceRaised,
                'canvas': c.canvas,
              };
              for (final MapEntry(key: groundName, value: ground) in grounds.entries) {
                need('$where: ink on $groundName', contrast(c.ink, ground), 7);
                need('$where: inkMuted on $groundName', contrast(c.inkMuted, ground), text);
                need('$where: accentInk on $groundName', contrast(c.accentInk, ground), text);
                need('$where: dangerInk on $groundName', contrast(c.dangerInk, ground), text);
                need('$where: ruleStrong on $groundName', contrast(c.ruleStrong, ground), edge);
                need('$where: focus on $groundName', contrast(c.focus, ground), edge);
              }
              need('$where: ink on accentSubtle', contrast(c.ink, c.accentSubtle), text);
              need('$where: inkMuted on accentSubtle', contrast(c.inkMuted, c.accentSubtle), text);
              need('$where: accentInk on accentSubtle', contrast(c.accentInk, c.accentSubtle), text);
              need('$where: dangerInk on dangerSubtle', contrast(c.dangerInk, c.dangerSubtle), text);
              need('$where: onAccent on accent', contrast(c.onAccent, c.accent), text);
              need('$where: onDanger on danger', contrast(c.onDanger, c.danger), text);
              need('$where: onInverse on inverse', contrast(c.onInverse, c.inverse), 7);
              need('$where: accent shows on the background', contrast(c.accent, c.background), 3);
              need('$where: danger shows on the background', contrast(c.danger, c.background), 3);
            }
            for (final swatch in scheme.swatches.all) {
              need(
                '$accentName: ${swatch.name.name} mark on the page',
                contrast(swatch.mark, scheme.colors.background),
                high ? 3 : 2,
              );
            }
          }
          expect(failures, isEmpty, reason: failures.take(40).join('\n'));
        },
      );
    }
  }

  test('the grounds of a scheme stand apart: a keypad\'s two kinds of key differ in the dark too', () {
    for (final scheme in [KScheme.light, KScheme.dark]) {
      final c = scheme.colors;
      expect(contrast(c.surfaceSunken, c.canvas), greaterThanOrEqualTo(1.05), reason: '$scheme');
      expect(contrast(c.background, c.surfaceSunken), greaterThanOrEqualTo(1.05), reason: '$scheme');
    }
  });

  test('the neutrals are warm, light and dark', () {
    for (final scheme in [KScheme.light, KScheme.dark]) {
      final c = scheme.colors;
      for (final color in [c.background, c.surfaceSunken, c.canvas, c.ink, c.inkMuted]) {
        // Warm: more red than blue, as off-white and near-black are.
        expect(color.r, greaterThanOrEqualTo(color.b), reason: '$scheme $color');
      }
    }
  });

  test('a scheme, its colours and its theme are values: equal when built twice', () {
    expect(const KScheme(brightness: Brightness.dark), KScheme.dark);
    expect(KScheme.dark.colors, KScheme.dark.colors);
    expect(KlakuThemeData.dark(), KlakuThemeData.dark());
    expect(KlakuThemeData.dark().hashCode, KlakuThemeData.dark().hashCode);
    expect(KlakuThemeData.light(), isNot(KlakuThemeData.dark()));
    expect(KlakuThemeData.light(), isNot(KlakuThemeData.light(density: KDensity.comfortable)));
  });

  test('a theme eases from one scheme to another, its colours role by role', () {
    final a = KlakuThemeData.light(), b = KlakuThemeData.dark();
    expect(KlakuThemeData.lerp(a, b, 0), a);
    expect(KlakuThemeData.lerp(a, b, 1), b);
    final middle = KlakuThemeData.lerp(a, b, 0.5);
    expect(middle.colors.background, Color.lerp(a.colors.background, b.colors.background, 0.5));
    expect(
      middle.swatches[KSwatchName.butter].paper,
      Color.lerp(a.swatches[KSwatchName.butter].paper, b.swatches[KSwatchName.butter].paper, 0.5),
    );
    // The scheme a tone is worked out from is the one being eased to.
    expect(KlakuThemeData.lerp(a, b, 0.1).scheme, KScheme.dark);
  });

  testWidgets('a theme built again with nothing changed rebuilds nothing under it', (tester) async {
    var builds = 0;
    final child = Builder(
      builder: (context) {
        KlakuTheme.of(context);
        builds++;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(KApp(home: child));
    await tester.pumpAndSettle();
    final before = builds;
    await tester.pumpWidget(KApp(home: child));
    await tester.pumpAndSettle();
    expect(builds, before);
  });

  testWidgets('a tone sets everything in it on its ground', (tester) async {
    late KColors inside;
    await tester.pumpWidget(
      KApp(
        themeMode: KThemeMode.light,
        home: KTone.swatch(
          KSwatchName.graphite,
          child: Builder(
            builder: (context) {
              inside = KlakuTheme.of(context).colors;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final graphite = KScheme.light.swatches[KSwatchName.graphite];
    expect(inside.background, graphite.paper);
    expect(inside.brightness, Brightness.dark, reason: 'graphite is the dark swatch in the light');
    expect(inside.ink, graphite.ink);
  });

  testWidgets('the system asking for more contrast gets it', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    late KlakuThemeData theme;
    await tester.pumpWidget(
      KApp(
        themeMode: KThemeMode.light,
        home: Builder(
          builder: (context) {
            theme = KlakuTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(theme.scheme.contrast, KContrast.high);
    expect(contrast(theme.colors.inkMuted, theme.colors.background), greaterThanOrEqualTo(7));
  });
}
