import 'dart:async';

import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect/klaku_connect.dart';

import '../data/services/environment.dart';
import 'devices/devices_state.dart';
import 'pair/pair_state.dart';

/// The app's state: the service reached through [environment], the devices
/// paired with this one, their pings, and pairing. Its notices are things to
/// tell a person as they happen, such as a device that forgot this one.
class ConnectViewModel extends KViewModel<String> {
  ConnectViewModel(this.environment);

  final ConnectEnvironment environment;

  KlakuConnect? _client;
  StreamSubscription<List<Device>>? _watching;
  StreamSubscription<Device>? _forgotten;
  ConnectStatus _status = ConnectStatus.connecting;
  String? _name;
  List<Device> _devices = const [];
  final _pings = <String, String>{};
  PairState _pair = const PairState();

  DevicesState get devices => DevicesState(
    status: _status,
    name: _name,
    notRunning: environment.notRunning,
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
    _forgotten = client.forgotten.listen((device) => tell('${device.name} forgot this device'));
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
        final milliseconds = ping.roundTrip.inMicroseconds / 1000;
        _pings[id] = '${milliseconds.toStringAsFixed(1)} ms, ${ping.direct ? 'direct' : 'through a relay'}';
      } on KlakuConnectException {
        _pings[id] = 'No answer';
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
    final name = device(id)?.name ?? 'the device';
    try {
      await client.forget(id);
      _pings.remove(id);
      return true;
    } on KlakuConnectException catch (error) {
      tell('Could not forget $name: ${error.message}');
      return false;
    }
  }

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
