import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_page.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';
import 'package:klaku_ui/testing.dart';
import 'package:klaku_window/klaku_window.dart';

/// Every screen of the calculator, light and dark, as goldens in
/// `test/screens/`.
void main() {
  testScreens('empty, then with a tape', (tester, scheme) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = CalculatorViewModel();
    addTearDown(vm.dispose);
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
}
