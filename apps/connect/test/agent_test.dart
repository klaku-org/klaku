import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_page.dart';

import 'fake_connect.dart';

/// Klaku Connect as an agent sees it: every screen ready to be read and used
/// through its semantics alone.
void main() {
  Future<void> pump(WidgetTester tester, FakeConnect? connect) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = ConnectViewModel(fakeEnvironment(connect));
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DevicesPage(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the devices and pairing are ready for an agent', (tester) async {
    await pump(tester, FakeConnect(paired: [laptop, desktop]));
    await expectAgentReady(tester);
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('with no devices, or no service, it is ready too', (tester) async {
    await pump(tester, FakeConnect());
    await expectAgentReady(tester);
    await pump(tester, null);
    await expectAgentReady(tester);
  });
}
