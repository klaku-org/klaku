/// Test helpers for every app: checks that what's on screen is usable by an
/// agent, which is the same as being usable by a screen reader, since both read
/// the same tree.
library;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'src/semantics_tree.dart';

/// Fails if an agent couldn't use what's on screen: something pressable with no
/// label, a text field that can't be focused or has no label or hint, or an
/// identifier shared by two nodes. Also checks Flutter's
/// [labeledTapTargetGuideline].
///
/// Every app's `test/agent_test.dart` runs this on each of its screens, and
/// `klaku_agent`'s `apps_test.dart` checks that they do.
Future<void> expectAgentReady(WidgetTester tester) async {
  final semantics = tester.ensureSemantics();
  await tester.pump();
  expect(agentProblems(), isEmpty, reason: 'An agent or a screen reader could not use these');
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  semantics.dispose();
}

/// The problems [expectAgentReady] fails on, one per line, across every
/// window's tree.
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

/// Every node an agent sees, in every window, depth first, as returned by
/// [SemanticsTree.windows].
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
