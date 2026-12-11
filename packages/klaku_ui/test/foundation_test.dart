import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// WCAG's contrast ratio of [a] over [b], [a] blended onto [b] first.
double contrast(Color a, Color b) {
  double luminance(Color c) {
    double channel(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
  }

  final over = luminance(Color.alphaBlend(a, b));
  final under = luminance(b);
  return (max(over, under) + 0.05) / (min(over, under) + 0.05);
}

void main() {
  test('nothing in the design system imports Material or Cupertino', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') &&
              ['package:flutter/material.dart', 'package:flutter/cupertino.dart', 'package:material_ui', 'package:cupertino_ui']
                  .any(line.contains))
            '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });

  for (final colors in [KColors.light, KColors.dark]) {
    group('${colors.brightness.name} colours', () {
      final surfaces = {'background': colors.background, 'surfaceSunken': colors.surfaceSunken, 'surfaceRaised': colors.surfaceRaised, 'canvas': colors.canvas};

      for (final MapEntry(key: surface, value: under) in surfaces.entries) {
        for (final MapEntry(key: name, value: text) in {
          'ink': colors.ink,
          'inkMuted': colors.inkMuted,
          'accentInk': colors.accentInk,
          'dangerInk': colors.dangerInk,
        }.entries) {
          test('$name reads on $surface', () => expect(contrast(text, under), greaterThanOrEqualTo(4.5)));
        }
        test('a control\'s edge shows on $surface', () => expect(contrast(colors.ruleStrong, under), greaterThanOrEqualTo(3)));
        test('focus shows on $surface', () => expect(contrast(colors.focus, under), greaterThanOrEqualTo(3)));
      }

      test('text reads on the fills', () {
        expect(contrast(colors.onAccent, colors.accent), greaterThanOrEqualTo(4.5));
        expect(contrast(colors.onDanger, colors.danger), greaterThanOrEqualTo(4.5));
        expect(contrast(colors.onInverse, colors.inverse), greaterThanOrEqualTo(4.5));
        expect(contrast(colors.ink, colors.accentSubtle), greaterThanOrEqualTo(4.5));
        expect(contrast(colors.accentInk, colors.accentSubtle), greaterThanOrEqualTo(4.5));
      });

      test('the fills show on the background', () {
        expect(contrast(colors.accent, colors.background), greaterThanOrEqualTo(3));
        expect(contrast(colors.danger, colors.background), greaterThanOrEqualTo(3));
      });
    });
  }

  for (final (name, swatches) in [('light', KSwatches.light), ('dark', KSwatches.dark)]) {
    test('every $name swatch\'s ink, muted too, reads on its paper', () {
      for (final swatch in swatches.all) {
        expect(contrast(swatch.ink, swatch.paper), greaterThanOrEqualTo(7), reason: swatch.name.name);
        expect(contrast(swatch.inkMuted, swatch.paper), greaterThanOrEqualTo(4.5), reason: swatch.name.name);
      }
    });
  }

  test('every line height and control height falls on the baseline', () {
    final type = KTypography.standard;
    for (final (name, style) in [
      ('hero', type.hero),
      ('display', type.display),
      ('title', type.title),
      ('headline', type.headline),
      ('strong', type.strong),
      ('body', type.body),
      ('bodySmall', type.bodySmall),
      ('label', type.label),
      ('caption', type.caption),
      ('micro', type.micro),
    ]) {
      final line = style.fontSize! * style.height!;
      expect(line % KLayoutGrid.baseline, moreOrLessEquals(0, epsilon: 1e-9), reason: '$name is $line');
    }
    for (final density in [KDensity.compact, KDensity.comfortable]) {
      for (final size in [density.controlHeight, density.iconButtonSize, density.rowPadding, density.menuItemHeight, density.commandHeight, density.commandMinWidth, density.minHitSize]) {
        expect(size % KLayoutGrid.baseline, 0, reason: '$density');
      }
    }
  });

  test('a corner inside another follows it, and is never less than square', () {
    expect(KRadius.inside(const Radius.circular(6), 4), const Radius.circular(2));
    expect(KRadius.inside(const Radius.circular(0), 4), Radius.zero);
  });

  test('density follows the platform', () {
    expect(KDensity.forPlatform(TargetPlatform.linux), KDensity.compact);
    expect(KDensity.forPlatform(TargetPlatform.android), KDensity.comfortable);
    expect(KDensity.comfortable.minHitSize, 48);
  });

  test('a theme eases from light to dark', () {
    final middle = KlakuThemeData.lerp(KlakuThemeData.light(), KlakuThemeData.dark(), 0.5);
    expect(middle.colors.background, Color.lerp(KColors.light.background, KColors.dark.background, 0.5));
    expect(KlakuThemeData.lerp(KlakuThemeData.light(), KlakuThemeData.dark(), 1).colors.ink, KColors.dark.ink);
  });

  testWidgets('the app is dark when the system is', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late KlakuThemeData theme;
    await tester.pumpWidget(KlakuApp(id: 'test', home: Builder(builder: (context) {
      theme = KlakuTheme.of(context);
      return const SizedBox();
    })));
    await tester.pumpAndSettle();
    expect(theme.brightness, Brightness.dark);
    expect(theme.density, KDensity.compact, reason: 'tests run as Android unless told; KlakuApp was given none');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('themeMode overrides the system', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late KlakuThemeData theme;
    await tester.pumpWidget(KlakuApp(id: 'test',
      themeMode: KThemeMode.light,
      density: KDensity.comfortable,
      home: Builder(builder: (context) {
        theme = KlakuTheme.of(context);
        return const SizedBox();
      }),
    ));
    expect(theme.brightness, Brightness.light);
    expect(theme.density, KDensity.comfortable);
  });
}
