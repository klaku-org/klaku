import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_desktop/src/data/services/environment.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_page.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_view_model.dart';

/// The desktop as an agent has it: each window's commands and its place in
/// the panel, named by the window, and worked by those names alone.
void main() {
  /// The desktop over invented windows; [body] runs on it, and the desktop
  /// is taken down before the test ends, its clock with it.
  Future<void> onDesktop(WidgetTester tester, Future<void> Function() body) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = DesktopViewModel(
      DesktopEnvironment.invented(),
      ratio: () => 1,
      clock: () => DateTime(2026, 12, 18, 9, 30),
    );
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DesktopPage(viewModel: vm),
      ),
    );
    await body();
    await tester.pumpWidget(const SizedBox());
    vm.dispose();
  }

  Iterable<Map<String, Object?>> nodes() sync* {
    Iterable<Map<String, Object?>> visit(List<Object?> list) sync* {
      for (final node in list.cast<Map<String, Object?>>()) {
        yield node;
        if (node['children'] case final List<Object?> children) yield* visit(children);
      }
    }

    for (final window in SemanticsTree.windows()) {
      yield* visit(window['nodes']! as List);
    }
  }

  Iterable<String> identifiers() => nodes().map((n) => n['identifier']).whereType<String>();

  Future<void> act(WidgetTester tester, String target, String action) async {
    var done = false;
    final acted = SemanticsTree.act(target, action).whenComplete(() => done = true);
    for (var frame = 0; !done && frame < 10; frame++) {
      await tester.pump();
    }
    await acted;
  }

  testWidgets('an agent can use it, windows open and one put away', (tester) async {
    await onDesktop(tester, () async {
      await expectAgentReady(tester);
      final semantics = tester.ensureSemantics();
      await act(tester, 'window.2.minimize', 'tap');
      semantics.dispose();
      await expectAgentReady(tester);
    });
  });

  testWidgets('a window is put away and brought back by name', (tester) async {
    final semantics = tester.ensureSemantics();
    await onDesktop(tester, () async {
      expect(identifiers(), containsAll(['window.1.close', 'window.2.close', 'panel.1', 'panel.2', 'panel.3']));

      await act(tester, 'window.2.minimize', 'tap');
      expect(identifiers(), isNot(contains('window.2.close')));
      expect(identifiers(), contains('panel.2'));

      await act(tester, 'panel.2', 'tap');
      expect(identifiers(), contains('window.2.close'));
    });
    semantics.dispose();
  });

  testWidgets('a window closed by name is gone', (tester) async {
    final semantics = tester.ensureSemantics();
    await onDesktop(tester, () async {
      await act(tester, 'window.1.close', 'tap');
      expect(identifiers(), isNot(contains('panel.1')));
    });
    semantics.dispose();
  });
}
