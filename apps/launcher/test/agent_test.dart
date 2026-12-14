import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_launcher/src/ui/home/home_page.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

/// The launcher as an agent, or a screen reader, has it: start, start
/// being arranged, a tile's menu, and apps, all usable through their
/// semantics.
void main() {
  testWidgets('start, arranging it, a menu, and apps', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = Fixture().viewModel;
    await vm.load();
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: HomePage(viewModel: vm)));

    await expectAgentReady(tester);

    // Arranging.
    await tester.longPress(find.widgetWithText(KAppTile, 'Phone'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // A tile's menu.
    await tester.tap(find.widgetWithText(KAppTile, 'Camera'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Apps.
    await tester.tap(find.text('all apps →'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });
}
