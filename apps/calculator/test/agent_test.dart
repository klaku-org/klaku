import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_page.dart';
import 'package:klaku_calculator/src/ui/calculator/calculator_view_model.dart';

/// The calculator as an agent has it: read and worked by its semantics
/// alone, through the names the page gives its controls.
void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = CalculatorViewModel();
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: CalculatorPage(viewModel: vm),
      ),
    );
  }

  /// Every node in the tree, depth first.
  List<Map<String, Object?>> nodes() {
    final all = <Map<String, Object?>>[];
    void visit(List<Object?> list) {
      for (final node in list.cast<Map<String, Object?>>()) {
        all.add(node);
        if (node['children'] case final List<Object?> children) visit(children);
      }
    }

    for (final window in SemanticsTree.windows()) {
      visit(window['nodes']! as List);
    }
    return all;
  }

  Map<String, Object?> named(String identifier) => nodes().singleWhere((n) => n['identifier'] == identifier);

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

    final keys = nodes().where((n) => (n['identifier'] as String?)?.startsWith('key.') ?? false).toList();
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
}
