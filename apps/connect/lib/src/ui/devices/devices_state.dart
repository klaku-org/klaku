import 'package:flutter/foundation.dart';

/// Whether the app has reached the service.
enum ConnectStatus { connecting, notRunning, ready }

/// The devices screen, as plain values.
@immutable
class DevicesState {
  const DevicesState({
    this.status = ConnectStatus.connecting,
    this.name,
    this.devices = const [],
    this.notRunning = '',
  });

  final ConnectStatus status;

  /// What this device is called, once known.
  final String? name;

  final List<DeviceRow> devices;

  /// What to do when no service answers.
  final String notRunning;
}

/// A paired device, as its row shows it.
@immutable
class DeviceRow {
  const DeviceRow({required this.id, required this.name, required this.online, this.ping, this.pinging = false});

  /// Its public key, in hex.
  final String id;
  final String name;
  final bool online;

  /// How the last ping went, as words: "4.5 ms, direct", or why it failed.
  final String? ping;

  /// Whether a ping is on its way.
  final bool pinging;
}
