import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/ui/app/app_page.dart';

import 'support.dart';

/// The keyboard as an agent or screen reader sees it: every page of keys, and
/// the suggestions, each a button labelled with what it types.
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

  testWidgets('each of its commands does what it says', (tester) async {
    final vm = appOver(FakeSetup(SetupStep.chosen));
    addTearDown(vm.dispose);
    await expectCommands(
      [...vm.commands, ...vm.settings.commands()],
      {
        'words': {},
        'learn': {'word': 'Zinnober'},
        'forget': {'word': 'Atlanta'},
        'setting_autocorrect': {},
        'set_autocorrect': {'value': false},
      },
    );
    expect(vm.words.words.learned, containsAll(['Klaku', 'Zinnober']));
    expect(vm.words.words.learned, isNot(contains('Atlanta')));
    expect(vm.autocorrect, isFalse);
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
