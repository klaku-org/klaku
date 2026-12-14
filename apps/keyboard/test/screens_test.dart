import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/ui/setup/setup_page.dart';
import 'package:klaku_keyboard/src/ui/setup/setup_view_model.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_ui/testing.dart';

import 'agent_test.dart' show FakeSetup;
import 'support.dart';

/// Every screen of the keyboard, light and dark, as goldens in
/// `test/screens/`.
void main() {
  testScreens('letters, suggestions, digits and symbols', (tester, scheme) async {
    await Fixture().pump(tester);
    await expectScreen(tester, 'letters', scheme);
    await typeOut(tester, 'he');
    await expectScreen(tester, 'suggestions', scheme);
    await press(tester, 'key.symbols');
    await expectScreen(tester, 'symbols', scheme);
    await press(tester, 'key.more');
    await expectScreen(tester, 'more_symbols', scheme);
  });

  testScreens('setting it up', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final step in SetupStep.values) {
      await tester.pumpWidget(KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: SetupPage(key: ValueKey(step), viewModel: SetupViewModel(FakeSetup(step), Fixture().personal..add('Klaku')..add('Atlanta'))),
      ));
      await expectScreen(tester, 'setup_${step.name}', scheme);
    }
  });
}
