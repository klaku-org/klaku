import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_launcher/src/ui/home/home_page.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_ui/testing.dart';

import 'support.dart';

/// Every screen of the launcher, light and dark, as goldens in
/// `test/screens/`.
void main() {
  testScreens('start, arranging it, a menu, and apps', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = Fixture().viewModel;
    await vm.load();
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: HomePage(viewModel: vm)));
    await expectScreen(tester, 'start', scheme);

    await tester.longPress(find.widgetWithText(KAppTile, 'Phone'));
    await expectScreen(tester, 'arranging', scheme);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(KAppTile, 'Camera'), buttons: kSecondaryButton);
    await expectScreen(tester, 'menu', scheme);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('all apps →'));
    await expectScreen(tester, 'apps', scheme);
  });
}
