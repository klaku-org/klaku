import 'dart:async';

import 'package:klaku_connect/klaku_connect.dart';
import 'package:klaku_connect_app/src/data/services/environment.dart';

/// A service in memory: a device called [name], paired with [paired], whose
/// pings take [roundTrip] and whose invitation is [ticket].
class FakeConnect implements KlakuConnect {
  FakeConnect({
    this.name = 'Pixel',
    List<Device> paired = const [],
    this.ticket = 'C72P2SCDMEF2AG7CACQIIT4ZAJOCDGSFTFS6OIQLM2V4JQGRSMYQ',
    this.roundTrip = const Duration(microseconds: 4500),
  }) : _paired = List.of(paired);

  String name;
  final String ticket;
  final Duration roundTrip;
  List<Device> _paired;
  final _devices = StreamController<List<Device>>.broadcast();

  /// The invitations paired with, in order.
  final pairedWith = <String>[];

  /// Says the paired devices are now [devices].
  void devicesAre(List<Device> devices) {
    _paired = devices;
    _devices.add(devices);
  }

  @override
  String get app => 'connect';

  @override
  Future<ThisDevice> device() async => ThisDevice(id: 'a' * 64, name: name);

  @override
  Future<void> setName(String name) async => this.name = name;

  @override
  Stream<List<Device>> get devices {
    scheduleMicrotask(() => _devices.add(_paired));
    return _devices.stream;
  }

  @override
  Future<String> invite({Duration? lifetime}) async => ticket;

  @override
  Future<void> pair(String ticket) async {
    if (ticket != 'GOOD') throw const KlakuConnectException('not a pairing ticket');
    pairedWith.add(ticket);
  }

  @override
  Future<Ping> ping(String device) async => Ping(roundTrip: roundTrip, direct: true);

  @override
  Future<Link> open(String device, String protocol) => throw UnimplementedError();

  @override
  Stream<Link> accept(String protocol) => const Stream.empty();

  @override
  Future<void> close() async => _devices.close();
}

/// An environment whose service is [connect], or none.
ConnectEnvironment fakeEnvironment(FakeConnect? connect) =>
    ConnectEnvironment(connect: () async => connect, notRunning: 'Start it with klaku-connect serve.');

const laptop = Device(
  id: 'b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0',
  name: 'laptop',
  online: true,
);
const desktop = Device(
  id: 'c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0c0',
  name: 'desktop',
  online: false,
);
