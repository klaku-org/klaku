import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect_app/src/data/services/environment.dart';
import 'package:klaku_connect_app/src/domain/camera.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_page.dart';

import 'fake_connect.dart';

/// Klaku Connect as an agent sees it: every screen ready to be read and used
/// through its semantics alone.
void main() {
  Future<void> pump(WidgetTester tester, FakeConnect? connect, {Scanner? scanner}) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = ConnectViewModel(fakeEnvironment(connect, scanner: scanner));
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DevicesPage(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a device, and forgetting it, are ready for an agent', (tester) async {
    await pump(tester, FakeConnect(paired: [laptop, desktop]));
    await tester.tap(find.text('laptop'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.tap(find.bySemanticsIdentifier('forget'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('the devices and pairing are ready for an agent', (tester) async {
    await pump(tester, FakeConnect(paired: [laptop, desktop]));
    await expectAgentReady(tester);
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('scanning is ready for an agent', (tester) async {
    await pump(tester, FakeConnect(), scanner: fakeScanner());
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.ensureVisible(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('a camera that cannot be used is ready for an agent', (tester) async {
    await pump(tester, FakeConnect(), scanner: fakeScanner(error: CameraProblem.failed));
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('scan'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('with no devices, or no service, it is ready too', (tester) async {
    await pump(tester, FakeConnect());
    await expectAgentReady(tester);
    await pump(tester, null);
    await expectAgentReady(tester);
  });

  test('each of its commands does what it says', () async {
    final vm = ConnectViewModel(fakeEnvironment(FakeConnect(paired: [laptop, desktop])));
    addTearDown(vm.dispose);
    await vm.start();
    await expectCommands(vm.commands, {
      'devices': {},
      'ping': {'device': 'device:${laptop.id}'},
      'invite': {},
      'pair': {'ticket': goodTicket},
      'forget': {'device': desktop.id},
    });
    final devices = vm.commands.firstWhere((c) => c.id == 'devices');
    expect([for (final d in (await devices({}))! as List) (d as Map)['name']], ['laptop']);
    final ping = vm.commands.firstWhere((c) => c.id == 'ping');
    await expectLater(ping({'device': 'nobody'}), throwsA(isA<CommandError>()));
  });
}
