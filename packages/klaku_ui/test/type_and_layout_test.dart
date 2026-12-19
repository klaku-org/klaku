import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  group('the text scale', () {
    const system = TextScaler.linear(2);
    const scaler = KTextScaler(system);

    test('grows body text as the system asks', () {
      expect(scaler.scale(15), 30);
    });

    test('grows the largest type by half as much, so a heading stays a heading', () {
      expect(scaler.scale(112), 112 * 1.5);
      final title = scaler.scale(24) / 24;
      expect(title, lessThan(2));
      expect(title, greaterThan(1.5));
    });

    test('shrinks as the system does, evenly', () {
      expect(const KTextScaler(TextScaler.linear(0.8)).scale(100), 80);
    });

    testWidgets('is the app\'s', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      late TextScaler inApp;
      await tester.pumpWidget(
        KApp(
          home: Builder(
            builder: (context) {
              inApp = MediaQuery.textScalerOf(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(inApp, isA<KTextScaler>());
      expect(inApp.scale(15), 30);
    });
  });

  testWidgets('the layout grid is the room\'s, not the screen\'s', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late KLayoutGrid page, pane;
    await tester.pumpWidget(
      KApp(
        home: Row(
          children: [
            Expanded(
              child: Builder(
                builder: (context) {
                  page = KLayoutGrid.of(context);
                  return const SizedBox();
                },
              ),
            ),
            SizedBox(
              width: 320,
              child: KLayoutScope(
                child: Builder(
                  builder: (context) {
                    pane = KLayoutGrid.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
    expect(page.columns, 12);
    expect(pane.columns, 4);
    expect(pane.gutter, KSpace.s8);
  });

  testWidgets('a subtree can be set at another density', (tester) async {
    late KDensity inside;
    await tester.pumpWidget(
      KApp(
        density: KDensity.comfortable,
        home: KDensityScope(
          density: KDensity.compact,
          child: Builder(
            builder: (context) {
              inside = KlakuTheme.of(context).density;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(inside, KDensity.compact);
  });

  test('prose keeps its proportions at any size, code in the monospace face', () {
    final prose = KTypography.standard.prose(20);
    expect(prose.heading1.fontSize, 28);
    expect(prose.code.fontFamily, contains(KFaces.mono));
    expect(KTypography.standard.prose(20), KTypography.standard.prose(20));
  });
}
