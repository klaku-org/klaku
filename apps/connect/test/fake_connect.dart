import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_connect/klaku_connect.dart';
import 'package:klaku_connect_app/src/data/services/environment.dart';
import 'package:klaku_connect_app/src/domain/camera.dart';
import 'package:klaku_connect_app/src/domain/service.dart';
import 'package:klaku_ui/klaku_ui.dart';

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

  final _forgotten = StreamController<Device>.broadcast();

  /// Says the paired devices are now [devices].
  void devicesAre(List<Device> devices) {
    _paired = devices;
    _devices.add(devices);
  }

  /// Says [device] has forgotten this one, which forgets it in turn.
  void forgottenBy(Device device) {
    devicesAre([
      for (final paired in _paired)
        if (paired.id != device.id) paired,
    ]);
    _forgotten.add(device);
  }

  @override
  Stream<Device> get forgotten => _forgotten.stream;

  @override
  Future<void> forget(String device) async {
    if (!_paired.any((paired) => paired.id == device)) {
      throw const KlakuConnectException('this device has not paired with it');
    }
    devicesAre([
      for (final paired in _paired)
        if (paired.id != device) paired,
    ]);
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

  /// Pairs with any ticket that begins `GOOD`, such as [goodTicket], and
  /// refuses the rest.
  @override
  Future<void> pair(String ticket) async {
    if (!ticket.startsWith('GOOD')) throw const KlakuConnectException('not a pairing ticket');
    pairedWith.add(ticket);
  }

  @override
  Future<Ping> ping(String device) async => Ping(roundTrip: roundTrip, direct: true);

  @override
  Future<Link> open(String device, String protocol) => throw UnimplementedError();

  @override
  Stream<Link> accept(String protocol) => const Stream.empty();

  @override
  Future<void> close() async {
    await _devices.close();
    await _forgotten.close();
  }
}

/// An environment whose service is [connect], or none, and whose camera is
/// [scanner], or none.
ConnectEnvironment fakeEnvironment(FakeConnect? connect, {Scanner? scanner}) =>
    ConnectEnvironment(connect: () async => connect, service: ServiceRun.daemon, scanner: scanner);

/// An invitation shaped as a real one is, which [FakeConnect] pairs with.
const goodTicket = 'GOODGOODGOODGOODGOODGOODGOODGOOD';

/// A camera that reads [codes] in order as it opens, or fails with [error].
Scanner fakeScanner({List<String> codes = const [], CameraProblem? error}) =>
    ({required onCode, required onError}) => _FakeCamera(codes: codes, error: error, onCode: onCode, onError: onError);

class _FakeCamera extends StatefulWidget {
  const _FakeCamera({required this.codes, required this.error, required this.onCode, required this.onError});

  final List<String> codes;
  final CameraProblem? error;
  final ValueChanged<String> onCode;
  final ValueChanged<CameraProblem> onError;

  @override
  State<_FakeCamera> createState() => _FakeCameraState();
}

class _FakeCameraState extends State<_FakeCamera> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.error case final error?) widget.onError(error);
      widget.codes.forEach(widget.onCode);
    });
  }

  @override
  Widget build(BuildContext context) => ColoredBox(color: KlakuTheme.of(context).colors.inkFaint);
}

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
