import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_page.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';

/// The calculator as an agent sees it: read and operated through its semantics
/// alone, using the identifiers the page gives its controls.
void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = CalculatorViewModel();
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: CalculatorPage(viewModel: vm),
      ),
    );
  }

  Map<String, Object?> named(String identifier) => agentNodes().singleWhere((n) => n['identifier'] == identifier);

  Future<void> act(WidgetTester tester, String target, String action, [Object? argument]) async {
    // It waits on the frames it causes, which here are pumped.
    var done = false;
    final acted = SemanticsTree.act(target, action, argument: argument).whenComplete(() => done = true);
    for (var frame = 0; !done && frame < 10; frame++) {
      await tester.pump();
    }
    await acted;
  }

  testWidgets('an agent can use it, empty and with a tape', (tester) async {
    await pumpPage(tester);
    await expectAgentReady(tester);

    final semantics = tester.ensureSemantics();
    await act(tester, 'sum', 'setText', '12×4');
    await act(tester, 'key.equals', 'tap');
    semantics.dispose();
    await expectAgentReady(tester);
  });

  testWidgets('every key is named and pressed by its name', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    final keys = agentNodes().where((n) => (n['identifier'] as String?)?.startsWith('key.') ?? false).toList();
    expect(keys, hasLength(20));
    expect(named('key.7'), containsPair('role', 'button'));
    expect(named('key.7')['actions'], contains('tap'));

    for (final key in ['key.1', 'key.2', 'key.times', 'key.4', 'key.equals']) {
      await act(tester, key, 'tap');
    }
    expect(named('tape.0'), containsPair('label', '12 × 4 = 48'));
    expect(named('answer'), containsPair('label', '48'));
    semantics.dispose();
  });

  testWidgets('the sum takes text set on it', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    await act(tester, 'sum', 'setText', '0.1+0.2');
    expect(named('sum'), containsPair('value', '0.1+0.2'));
    await act(tester, 'key.equals', 'tap');
    expect(named('answer'), containsPair('label', '0.3'));
    semantics.dispose();
  });

  testWidgets('says what cannot be done', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(tester);

    expect(() => SemanticsTree.act('key.nothing', 'tap'), throwsA(isA<AgentError>()));
    expect(() => SemanticsTree.act('answer', 'tap'), throwsA(isA<AgentError>()));
    semantics.dispose();
  });

  test('each of its commands does what it says', () async {
    final vm = CalculatorViewModel();
    addTearDown(vm.dispose);
    await expectCommands(vm.commands, {
      'evaluate': {'sum': '12*(3+4)'},
      'tape': {},
      'clear': {},
      'clear_tape': {},
    });
    final evaluate = vm.commands.firstWhere((c) => c.id == 'evaluate');
    expect(await evaluate({'sum': '1/3*3'}), {'result': '1'});
    expect(await evaluate({'sum': '1/0'}), {'error': "Can't divide by zero"});
    expect(vm.state.tape.single.sum, '1 ÷ 3 × 3');
  });
}
