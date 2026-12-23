import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect_app/src/data/services/environment.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_page.dart';
import 'package:klaku_ui/testing.dart';

import 'fake_connect.dart';

/// Goldens of every screen, light and dark, in `test/screens/`.
void main() {
  Future<void> pump(WidgetTester tester, FakeConnect? connect, {Scanner? scanner}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = ConnectViewModel(fakeEnvironment(connect, scanner: scanner));
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DevicesPage(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
  }

  testScreens('devices, then a device, pinged, then pairing', (tester, scheme) async {
    await pump(tester, FakeConnect(paired: [laptop, desktop]));
    await expectScreen(tester, 'devices', scheme);

    await tester.tap(find.text('laptop'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'device', scheme);

    await tester.tap(find.bySemanticsIdentifier('ping'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'pinged', scheme);

    await tester.tap(find.bySemanticsIdentifier('forget'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'forget', scheme);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('back'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'pair', scheme);
  });

  testScreens('pairing with a camera, then scanning', (tester, scheme) async {
    await pump(tester, FakeConnect(), scanner: fakeScanner());
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'pair_camera', scheme);

    await tester.tap(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'scan', scheme);
  });

  testScreens('a camera that cannot be used', (tester, scheme) async {
    await pump(tester, FakeConnect(), scanner: fakeScanner(error: 'Klaku Connect may not use the camera.'));
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await expectScreen(tester, 'no_camera', scheme);
  });

  testScreens('no devices yet', (tester, scheme) async {
    await pump(tester, FakeConnect());
    await expectScreen(tester, 'empty', scheme);
  });

  testScreens('not running', (tester, scheme) async {
    await pump(tester, null);
    await expectScreen(tester, 'not_running', scheme);
  });
}
