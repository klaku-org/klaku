import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:klaku_connect/klaku_connect.dart';

import '../data/services/environment.dart';
import 'devices/devices_state.dart';
import 'pair/pair_state.dart';

/// The app's state: the service reached through [environment], the devices
/// paired with this one, their pings, and pairing.
class ConnectViewModel extends ChangeNotifier {
  ConnectViewModel(this.environment);

  final ConnectEnvironment environment;

  KlakuConnect? _client;
  StreamSubscription<List<Device>>? _watching;
  StreamSubscription<Device>? _forgotten;
  final _notices = StreamController<String>.broadcast();
  ConnectStatus _status = ConnectStatus.connecting;
  String? _name;
  List<Device> _devices = const [];
  final _pings = <String, String>{};
  final _pinging = <String>{};
  PairState _pair = const PairState();
  bool _disposed = false;

  DevicesState get devices => DevicesState(
    status: _status,
    name: _name,
    notRunning: environment.notRunning,
    devices: [
      for (final device in _devices)
        DeviceRow(
          id: device.id,
          name: device.name,
          online: device.online,
          ping: _pings[device.id],
          pinging: _pinging.contains(device.id),
        ),
    ],
  );

  /// The paired device [id], as its row shows it, or null once it is no
  /// longer paired.
  DeviceRow? device(String id) => devices.devices.where((device) => device.id == id).firstOrNull;

  PairState get pair => _pair;

  /// Things to tell a person as they happen, such as a device that forgot
  /// this one.
  Stream<String> get notices => _notices.stream;

  /// Reaches the service, and starts watching the devices.
  Future<void> start() async {
    _status = ConnectStatus.connecting;
    _changed();
    final client = await environment.connect();
    if (_disposed) {
      await client?.close();
      return;
    }
    if (client == null) {
      _status = ConnectStatus.notRunning;
      _changed();
      return;
    }
    _client = client;
    _watching = client.devices.listen((devices) {
      _devices = devices;
      _changed();
    });
    _forgotten = client.forgotten.listen((device) => _tell('${device.name} forgot this device'));
    try {
      _name = (await client.device()).name;
      _status = ConnectStatus.ready;
    } on KlakuConnectException {
      _status = ConnectStatus.notRunning;
    }
    _changed();
  }

  /// Pings the paired device [id].
  Future<void> ping(String id) async {
    final client = _client;
    if (client == null || _pinging.contains(id)) return;
    _pinging.add(id);
    _changed();
    try {
      final ping = await client.ping(id);
      final milliseconds = ping.roundTrip.inMicroseconds / 1000;
      _pings[id] = '${milliseconds.toStringAsFixed(1)} ms, ${ping.direct ? 'direct' : 'through a relay'}';
    } on KlakuConnectException {
      _pings[id] = 'No answer';
    }
    _pinging.remove(id);
    _changed();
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
    _changed();
  }

  /// Pairs with the device that made [ticket], answering whether it worked.
  Future<bool> pairWith(String ticket) async {
    final client = _client;
    if (client == null || ticket.trim().isEmpty) return false;
    _pair = PairState(ticket: _pair.ticket, pairing: true);
    _changed();
    try {
      await client.pair(ticket.trim());
      _pair = PairState(ticket: _pair.ticket);
      _changed();
      return true;
    } on KlakuConnectException catch (error) {
      _pair = PairState(ticket: _pair.ticket, error: error.message);
      _changed();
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
      _tell('Could not forget $name: ${error.message}');
      return false;
    }
  }

  void _tell(String notice) {
    if (!_notices.isClosed) _notices.add(notice);
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _watching?.cancel();
    _forgotten?.cancel();
    _notices.close();
    _client?.close();
    super.dispose();
  }
}
