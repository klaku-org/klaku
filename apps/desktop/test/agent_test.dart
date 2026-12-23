import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_desktop/src/data/services/environment.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_page.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_view_model.dart';

/// The desktop as an agent sees it: each window's controls and panel entry,
/// identified by window, and operated through those identifiers alone.
void main() {
  /// Runs [body] on a desktop with invented windows, and tears the desktop and
  /// its clock down before the test ends.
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
    // The page disposes the view model it owns.
    await tester.pumpWidget(const SizedBox());
  }

  Iterable<String> identifiers() => agentNodes().map((n) => n['identifier']).whereType<String>();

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

  testWidgets('each of its commands does what it says', (tester) async {
    final vm = DesktopViewModel(DesktopEnvironment.invented(), ratio: () => 1, clock: () => DateTime(2026, 12, 18));
    await tester.pump();
    final windows = vm.state.windows;
    expect(windows, isNotEmpty);
    await expectCommands(vm.commands, {
      'windows': {},
      'focus': {'window': 'window:${windows.first.id}'},
      'close': {'window': '${windows.last.id}'},
    });
    await tester.pump();
    expect(vm.state.windows.map((w) => w.id), isNot(contains(windows.last.id)));
    // Before the test ends, which its clock's timer must not outlive.
    vm.dispose();
  });
}
