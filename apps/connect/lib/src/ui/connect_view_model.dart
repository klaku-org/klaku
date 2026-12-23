import 'dart:async';

import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect/klaku_connect.dart';

import '../data/services/environment.dart';
import '../domain/ping.dart';
import 'devices/devices_state.dart';
import 'pair/pair_state.dart';
import 'strings.dart';

/// Something to tell a person as it happens.
sealed class ConnectNotice {
  const ConnectNotice();
}

/// The paired device [name] forgot this one.
class Forgot extends ConnectNotice {
  const Forgot(this.name);

  final String name;
}

/// Forgetting the device [name] failed, for the service's reason [detail].
class ForgetFailed extends ConnectNotice {
  const ForgetFailed(this.name, this.detail);

  final String name;
  final String detail;
}

/// The app's state: the service reached through [environment], the devices
/// paired with this one, their pings, and pairing.
class ConnectViewModel extends KViewModel<ConnectNotice> {
  ConnectViewModel(this.environment);

  final ConnectEnvironment environment;

  KlakuConnect? _client;
  StreamSubscription<List<Device>>? _watching;
  StreamSubscription<Device>? _forgotten;
  ConnectStatus _status = ConnectStatus.connecting;
  String? _name;
  List<Device> _devices = const [];
  final _pings = <String, PingResult>{};
  PairState _pair = const PairState();

  DevicesState get devices => DevicesState(
    status: _status,
    name: _name,
    service: environment.service,
    devices: [
      for (final device in _devices)
        DeviceRow(id: device.id, name: device.name, online: device.online, ping: _pings[device.id]),
    ],
  );

  /// The paired device [id], as its row shows it, or null once it is no
  /// longer paired.
  DeviceRow? device(String id) => devices.devices.where((device) => device.id == id).firstOrNull;

  PairState get pair => _pair;

  /// Reaches the service, and starts watching the devices. Called again to
  /// try once more, it lets go of the service it reached before.
  @override
  Future<void> start() async {
    await _letGo();
    _status = ConnectStatus.connecting;
    notifyListeners();
    final client = await environment.connect();
    if (disposed) {
      await client?.close();
      return;
    }
    if (client == null) {
      _status = ConnectStatus.notRunning;
      notifyListeners();
      return;
    }
    _client = client;
    _watching = client.devices.listen((devices) {
      _devices = devices;
      notifyListeners();
    });
    _forgotten = client.forgotten.listen((device) => tell(Forgot(device.name)));
    try {
      _name = (await client.device()).name;
      _status = ConnectStatus.ready;
    } on KlakuConnectException {
      _status = ConnectStatus.notRunning;
    }
    notifyListeners();
  }

  /// Pings the paired device [id].
  Future<void> ping(String id) async {
    final client = _client;
    if (client == null || running(('ping', id))) return;
    await run(('ping', id), () async {
      try {
        final ping = await client.ping(id);
        _pings[id] = Pinged(ping.roundTrip, direct: ping.direct);
      } on KlakuConnectException {
        _pings[id] = const NoAnswer();
      }
    });
  }

  /// Makes a new invitation for another device to pair with, forgetting the
  /// last one. Says so only once it is made, so a screen can ask for it as it
  /// is built.
  Future<void> invite() async {
    final client = _client;
    if (client == null) return;
    _pair = const PairState();
    try {
      _pair = PairState(ticket: await client.invite());
    } on KlakuConnectException catch (error) {
      _pair = PairState(error: error.message);
    }
    notifyListeners();
  }

  /// Pairs with the device that made [ticket], answering whether it worked.
  Future<bool> pairWith(String ticket) async {
    final client = _client;
    if (client == null || ticket.trim().isEmpty) return false;
    _pair = PairState(ticket: _pair.ticket, pairing: true);
    notifyListeners();
    try {
      await client.pair(ticket.trim());
      _pair = PairState(ticket: _pair.ticket);
      notifyListeners();
      return true;
    } on KlakuConnectException catch (error) {
      _pair = PairState(ticket: _pair.ticket, error: error.message);
      notifyListeners();
      return false;
    }
  }

  /// Forgets the paired device [id], which forgets this one in turn,
  /// answering whether it worked.
  Future<bool> forget(String id) async {
    final client = _client;
    if (client == null) return false;
    final name = device(id)?.name ?? id;
    try {
      await client.forget(id);
      _pings.remove(id);
      return true;
    } on KlakuConnectException catch (error) {
      tell(ForgetFailed(name, error.message));
      return false;
    }
  }

  static const _device = EntityArg('device', 'device', 'A device paired with this one.');
  static const _ticket = StringArg('ticket', "The other device's invitation, as it shows it.");

  /// [id] as an entity, named as its row shows it.
  AppEntity _entity(DeviceRow row) => AppEntity(kind: 'device', id: row.id, name: row.name);

  /// [id]'s row, or a [CommandError] if it is not paired.
  DeviceRow _paired(String id) => device(id) ?? (throw CommandError('No device $id is paired with this one'));

  @override
  List<AppCommand> get commands => [
    AppCommand(
      id: 'devices',
      description: 'The devices paired with this one, each with whether it is online and its last ping.',
      label: (context) => stringsOf(context).devices,
      effect: CommandEffect.read,
      result: {
        'type': 'array',
        'items': {
          ...AppEntity.schema('device'),
          'properties': {
            ...(AppEntity.schema('device')['properties']! as Map<String, Object?>),
            'online': {'type': 'boolean'},
            'ping': {'type': 'string'},
          },
        },
      },
      run: (_) => [
        for (final row in devices.devices)
          {..._entity(row).toJson(), 'online': row.online, 'ping': ?row.ping?.description},
      ],
    ),
    AppCommand(
      id: 'ping',
      description: 'Pings a paired device, answering how long it took and whether directly or through a relay.',
      label: (context) => stringsOf(context).ping,
      effect: CommandEffect.read,
      arguments: const [_device],
      result: const {'type': 'string'},
      run: (args) async {
        final id = _paired(args(_device)).id;
        await ping(id);
        return _pings[id]?.description;
      },
    ),
    AppCommand(
      id: 'invite',
      description: 'Makes an invitation another device can pair with, for ten minutes, answering it.',
      label: (context) => stringsOf(context).pairDevice,
      effect: CommandEffect.change,
      result: const {'type': 'string'},
      run: (_) async {
        await invite();
        return _pair.ticket ?? (throw CommandError(_pair.error ?? 'The service did not answer'));
      },
    ),
    AppCommand(
      id: 'pair',
      description: 'Pairs with the device that made an invitation, answering once it is paired.',
      label: (context) => stringsOf(context).pairButton,
      effect: CommandEffect.change,
      arguments: const [_ticket],
      run: (args) async {
        if (!await pairWith(args(_ticket))) throw CommandError(_pair.error ?? 'It could not pair');
        return null;
      },
    ),
    AppCommand(
      id: 'forget',
      description: 'Forgets a paired device, which forgets this one in turn.',
      label: (context) => stringsOf(context).forget,
      effect: CommandEffect.destroy,
      arguments: const [_device],
      run: (args) async {
        if (!await forget(_paired(args(_device)).id)) throw const CommandError('It could not be forgotten');
        return null;
      },
    ),
  ];

  /// Lets go of the service, if it was reached.
  Future<void> _letGo() async {
    await _watching?.cancel();
    await _forgotten?.cancel();
    await _client?.close();
    _watching = null;
    _forgotten = null;
    _client = null;
  }

  @override
  void dispose() {
    unawaited(_letGo());
    super.dispose();
  }
}
