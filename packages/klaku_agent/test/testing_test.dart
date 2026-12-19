import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';

void main() {
  Future<List<String>> problemsOf(WidgetTester tester, Widget child) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [child]),
      ),
    );
    final problems = agentProblems();
    semantics.dispose();
    return problems;
  }

  Widget box() => const SizedBox(width: 48, height: 48);

  testWidgets('something to press says what it is', (tester) async {
    expect(await problemsOf(tester, Semantics(button: true, onTap: () {}, child: box())), [contains('says nothing')]);
    expect(await problemsOf(tester, Semantics(button: true, label: 'Go', onTap: () {}, child: box())), isEmpty);
    expect(await problemsOf(tester, Semantics(onLongPress: () {}, child: box())), [contains('says nothing')]);
  });

  testWidgets('a field says what it is, and can be focused', (tester) async {
    expect(await problemsOf(tester, Semantics(textField: true, child: box())), [
      contains('a field that says nothing'),
      contains('nothing can focus'),
    ]);
    expect(await problemsOf(tester, Semantics(textField: true, label: 'Sum', onFocus: () {}, child: box())), isEmpty);
  });

  testWidgets('a name is one node', (tester) async {
    final twice = Row(
      children: [for (var i = 0; i < 2; i++) Semantics(container: true, identifier: 'key.7', label: '7', child: box())],
    );
    expect(await problemsOf(tester, twice), [contains('#key.7 names 2 nodes')]);
    // Merged into the node above, as a screen reader has it: the name is that
    // node's alone.
    final merged = MergeSemantics(
      child: Semantics(
        customSemanticsActions: {const CustomSemanticsAction(label: 'Move up'): () {}},
        child: Semantics(container: true, identifier: 'tile.a', label: 'A', onTap: () {}, child: box()),
      ),
    );
    expect(await problemsOf(tester, merged), isEmpty);
  });
}
