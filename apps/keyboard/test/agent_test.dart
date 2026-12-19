import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/ui/app/app_page.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

/// The keyboard as an agent, or a screen reader, has it: every page of
/// keys, and the words suggested, each a button named for what it types.
void main() {
  testWidgets('letters, suggestions, digits and symbols', (tester) async {
    final f = Fixture();
    await f.pump(tester);
    await expectAgentReady(tester);

    await typeOut(tester, 'he');
    await expectAgentReady(tester);

    await press(tester, 'key.symbols');
    await expectAgentReady(tester);
    await press(tester, 'key.more');
    await expectAgentReady(tester);
  });

  testWidgets('setting it up, at each step', (tester) async {
    for (final step in SetupStep.values) {
      await tester.pumpWidget(
        KlakuApp(
          id: 'test',
          density: KDensity.comfortable,
          home: AppPage(key: ValueKey(step), viewModel: appOver(FakeSetup(step))),
        ),
      );
      await tester.pumpAndSettle();
      await expectAgentReady(tester);
    }
    await press(tester, 'settings.words');
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });
}

class FakeSetup implements KeyboardSetup {
  FakeSetup(this._step);

  final SetupStep _step;

  @override
  Future<SetupStep> step() async => _step;

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<void> turnOn() async {}

  @override
  Future<void> choose() async {}
}
