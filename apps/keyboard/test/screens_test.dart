import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/l10n/generated/keyboard_strings.dart';
import 'package:klaku_keyboard/src/ui/app/app_page.dart';
import 'package:klaku_keyboard/src/ui/app/app_view_model.dart';
import 'package:klaku_ui/testing.dart';

import 'agent_test.dart' show FakeSetup;
import 'support.dart';

/// Goldens of every keyboard screen, light and dark, in `test/screens/`.
void main() {
  testScreens('letters, suggestions, digits and symbols', (tester, scheme) async {
    await Fixture().pump(tester);
    await expectScreen(tester, 'letters', scheme);
    await typeOut(tester, 'teh');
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
      await tester.pumpWidget(
        KlakuApp(
          id: 'test',
          density: KDensity.comfortable,
          home: AppPage(key: ValueKey(step), viewModel: appOver(FakeSetup(step))),
        ),
      );
      await expectScreen(tester, 'setup_${step.name}', scheme);
    }
    await press(tester, 'settings.words');
    await tester.pumpAndSettle();
    await expectScreen(tester, 'words', scheme);
  });

  testScreens('no words yet', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final f = Fixture();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: AppPage(viewModel: AppViewModel(FakeSetup(SetupStep.chosen), f.personal, f.settings)),
      ),
    );
    await tester.pumpAndSettle();
    await press(tester, 'settings.words');
    await tester.pumpAndSettle();
    await expectScreen(tester, 'words_none', scheme);
  });

  // In German, whose words run longest: the settings, once it is set up.
  testScreens('in German', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        locale: const Locale('de'),
        localizationsDelegates: const [KeyboardStrings.delegate],
        home: AppPage(viewModel: appOver(FakeSetup(SetupStep.chosen))),
      ),
    );
    await tester.pumpAndSettle();
    await expectScreen(tester, 'german', scheme);
  });
}
