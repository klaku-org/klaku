/// For each app's tests: whether what is on screen can be used by an agent,
/// which is whether a screen reader can, the two reading the same tree.
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'src/semantics_tree.dart';

/// Fails where an agent could not use what is on screen: something to
/// press that says nothing, a field that cannot be focused or says nothing,
/// or a name two nodes share. Flutter's [labeledTapTargetGuideline] too.
///
/// Every app's `test/agent_test.dart` runs it over each of its screens;
/// `klaku_agent`'s `apps_test.dart` holds that.
Future<void> expectAgentReady(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  await tester.pump();
  expect(agentProblems(), isEmpty, reason: 'An agent or a screen reader could not use these');
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  semantics.dispose();
}

/// What [expectAgentReady] fails on, a line each, in every window's tree.
List<String> agentProblems() {
  final problems = <String>[];
  final named = <String, int>{};
  for (final view in RendererBinding.instance.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root == null) continue;
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      if (node.isInvisible || data.flagsCollection.isHidden) return;
      final says = data.label.isNotEmpty || data.value.isNotEmpty || data.tooltip.isNotEmpty;
      final actions = [
        for (final a in SemanticsAction.values)
          if (data.hasAction(a)) a.name,
      ];
      final what =
          'node ${node.id}${data.identifier.isEmpty ? '' : ' #${data.identifier}'} [${actions.join(', ')}], ${data.rect.size}';
      if (data.flagsCollection.isTextField) {
        if (!says && data.hint.isEmpty) {
          problems.add('$what: a field that says nothing; give it a semanticLabel or a placeholder');
        }
        if (!data.hasAction(SemanticsAction.tap) && !data.hasAction(SemanticsAction.focus)) {
          problems.add('$what: a field nothing can focus but a finger');
        }
      } else if ((data.hasAction(SemanticsAction.tap) || data.hasAction(SemanticsAction.longPress)) && !says) {
        problems.add('$what: something to press that says nothing; give it a label');
      }
      if (data.identifier.isNotEmpty) named[data.identifier] = (named[data.identifier] ?? 0) + 1;
      // Merged into this one, as a screen reader has them.
      if (!node.mergeAllDescendantsIntoThisNode) {
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }
    }

    visit(root);
  }
  for (final MapEntry(key: name, value: count) in named.entries) {
    if (count > 1) problems.add('#$name names $count nodes; an agent finds one by it');
  }
  return problems;
}

/// Every node an agent is given, in every window, depth first, as
/// [SemanticsTree.windows] gives them.
Iterable<Map<String, Object?>> agentNodes() sync* {
  Iterable<Map<String, Object?>> visit(List<Object?> list) sync* {
    for (final node in list.cast<Map<String, Object?>>()) {
      yield node;
      if (node['children'] case final List<Object?> children) yield* visit(children);
    }
  }

  for (final window in SemanticsTree.windows()) {
    yield* visit(window['nodes']! as List<Object?>);
  }
}
