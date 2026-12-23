import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_connect_app/src/domain/ping.dart';
import 'package:klaku_connect_app/src/domain/service.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_state.dart';

import 'fake_connect.dart';

void main() {
  test('without a service it says so, and what to do', () async {
    final vm = ConnectViewModel(fakeEnvironment(null));
    addTearDown(vm.dispose);
    await vm.start();
    expect(vm.devices.status, ConnectStatus.notRunning);
    expect(vm.devices.service, ServiceRun.daemon);
  });

  test('with one, it shows this device and the devices paired with it', () async {
    final vm = ConnectViewModel(fakeEnvironment(FakeConnect(paired: [laptop, desktop])));
    addTearDown(vm.dispose);
    await vm.start();
    await pumpEventQueue();
    expect(vm.devices.status, ConnectStatus.ready);
    expect(vm.devices.name, 'Pixel');
    expect([for (final d in vm.devices.devices) (d.name, d.online)], [('laptop', true), ('desktop', false)]);
  });

  test('the devices change as the service says', () async {
    final connect = FakeConnect();
    final vm = ConnectViewModel(fakeEnvironment(connect));
    addTearDown(vm.dispose);
    await vm.start();
    await pumpEventQueue();
    expect(vm.devices.devices, isEmpty);
    connect.devicesAre([laptop]);
    await pumpEventQueue();
    expect(vm.devices.devices.single.name, 'laptop');
  });

  test('a ping says how long it took and how it went', () async {
    final vm = ConnectViewModel(fakeEnvironment(FakeConnect(paired: [laptop])));
    addTearDown(vm.dispose);
    await vm.start();
    await pumpEventQueue();
    await vm.ping(laptop.id);
    expect(vm.devices.devices.single.ping, const Pinged(Duration(microseconds: 4500), direct: true));
  });

  test('pairing makes an invitation, and pairs with another', () async {
    final connect = FakeConnect();
    final vm = ConnectViewModel(fakeEnvironment(connect));
    addTearDown(vm.dispose);
    await vm.start();
    await vm.invite();
    expect(vm.pair.ticket, connect.ticket);
    expect(await vm.pairWith(' GOOD\n'), isTrue);
    expect(connect.pairedWith, ['GOOD']);
    expect(vm.pair.error, isNull);
  });

  test('a pairing that fails says why, and keeps the invitation', () async {
    final connect = FakeConnect();
    final vm = ConnectViewModel(fakeEnvironment(connect));
    addTearDown(vm.dispose);
    await vm.start();
    await vm.invite();
    expect(await vm.pairWith('hello'), isFalse);
    expect(vm.pair.error, 'not a pairing ticket');
    expect(vm.pair.ticket, connect.ticket);
  });
}
