import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_desktop/src/data/services/environment.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_page.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_view_model.dart';

/// The desktop's own shortcuts, as the compositor sends them.
void main() {
  testWidgets('Alt+Tab and Super+arrows reach the desktop', (tester) async {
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
    await tester.pump();
    int? focused() => vm.state.windows.where((w) => w.focused).single.id;
    expect(focused(), 3);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    expect(focused(), 2);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump();
    expect(vm.state.windows.singleWhere((w) => w.id == 2).maximized, isTrue);

    await tester.pumpWidget(const SizedBox());
    vm.dispose();
  });
}
