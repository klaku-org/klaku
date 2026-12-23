import 'package:flutter/foundation.dart';

import '../../domain/ping.dart';
import '../../domain/service.dart';

/// Whether the app has reached the service.
enum ConnectStatus { connecting, notRunning, ready }

/// The devices screen, as plain values.
@immutable
class DevicesState {
  const DevicesState({
    this.status = ConnectStatus.connecting,
    this.name,
    this.devices = const [],
    this.service = ServiceRun.daemon,
  });

  final ConnectStatus status;

  /// What this device is called, once known.
  final String? name;

  final List<DeviceRow> devices;

  /// How the service runs here, which says what to do when it does not
  /// answer.
  final ServiceRun service;
}

/// A paired device, as its row shows it.
@immutable
class DeviceRow {
  const DeviceRow({required this.id, required this.name, required this.online, this.ping});

  /// Its public key, in hex.
  final String id;
  final String name;
  final bool online;

  /// How the last ping went, if it was pinged.
  final PingResult? ping;
}
