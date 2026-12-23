import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/src/l10n/generated/calculator_strings.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_page.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';
import 'package:klaku_ui/testing.dart';

/// Goldens of every calculator screen, light and dark, in `test/screens/`.
void main() {
  testScreens('empty, then with a tape', (tester, scheme) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = CalculatorViewModel();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: CalculatorPage(viewModel: vm, window: const FramedWindow()),
      ),
    );
    await expectScreen(tester, 'empty', scheme);

    for (final key in ['1', '2', '×', '4', '=', '7', '÷', '3']) {
      // The keypad is last: the answer line above may show the same figure.
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    await expectScreen(tester, 'tape', scheme);
  });

  // In German, whose words run longest: why a sum has no answer.
  testScreens('in German', (tester, scheme) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        locale: const Locale('de'),
        localizationsDelegates: const [CalculatorStrings.delegate],
        home: CalculatorPage(viewModel: CalculatorViewModel(), window: const FramedWindow()),
      ),
    );
    for (final key in ['1', '÷', '0', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    await expectScreen(tester, 'german', scheme);
  });
}
