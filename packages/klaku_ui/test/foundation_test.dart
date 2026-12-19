import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  test('nothing in the design system imports Material or Cupertino', () {
    final offenders = [
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') &&
              [
                'package:flutter/material.dart',
                'package:flutter/cupertino.dart',
                'package:material_ui',
                'package:cupertino_ui',
              ].any(line.contains))
            '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });

  test('every line height and control height falls on the baseline', () {
    final type = KTypography.standard;
    for (final (name, style) in [
      ('hero', type.hero),
      ('display', type.display),
      ('heading', type.heading),
      ('title', type.title),
      ('headline', type.headline),
      ('name', type.name),
      ('strong', type.strong),
      ('body', type.body),
      ('bodySmall', type.bodySmall),
      ('label', type.label),
      ('caption', type.caption),
      ('micro', type.micro),
      ('item', type.item),
      ('mono', type.mono),
    ]) {
      final line = style.fontSize! * style.height!;
      expect(line % KLayoutGrid.baseline, moreOrLessEquals(0, epsilon: 1e-9), reason: '$name is $line');
    }
    for (final density in [KDensity.compact, KDensity.comfortable]) {
      for (final size in [
        density.controlHeight,
        density.iconButtonSize,
        density.rowPadding,
        KMenuSizes.itemHeight(density),
        KCommandSizes.height(density),
        KCommandSizes.minWidth(density),
        density.minHitSize,
      ]) {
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

  testWidgets('the app is dark when the system is', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late KlakuThemeData theme;
    await tester.pumpWidget(
      KApp(
        home: Builder(
          builder: (context) {
            theme = KlakuTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(theme.brightness, Brightness.dark);
    expect(theme.density, KDensity.compact, reason: 'tests run as Android unless told; KApp was given none');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('themeMode overrides the system', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late KlakuThemeData theme;
    await tester.pumpWidget(
      KApp(
        themeMode: KThemeMode.light,
        density: KDensity.comfortable,
        home: Builder(
          builder: (context) {
            theme = KlakuTheme.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(theme.brightness, Brightness.light);
    expect(theme.density, KDensity.comfortable);
  });
}
