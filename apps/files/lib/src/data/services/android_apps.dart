import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../domain/app.dart';
import 'app_source.dart';
import 'opener.dart';

/// The phone's apps, over a channel to `MainActivity`, which asks Android's
/// `LauncherApps` for them, their icons drawn to pictures there; and the
/// Home button, pressed while Files is home.
class AndroidApps implements AppSource {
  static const _channel = MethodChannel('org.klaku.files/apps');
  static const _changes = EventChannel('org.klaku.files/apps/changes');
  static const _home = MethodChannel('org.klaku.files/home');

  @override
  Stream<void> get changes => _changes.receiveBroadcastStream();

  var _known = const <String, InstalledApp>{};

  /// The app [id] names, as last read; none before the apps are read, or
  /// where it is not installed. What a pinned app's tile draws its icon by.
  InstalledApp? known(String id) => _known[id];

  @override
  Future<List<InstalledApp>> apps() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>('apps') ?? const [];
    final apps = [
      for (final row in rows)
        InstalledApp(
          id: row['id']! as String,
          label: row['label']! as String,
          image: MemoryImage(row['icon']! as Uint8List),
          tinted: row['themed']! as bool,
          colourImage: switch (row['colour']) {
            final Uint8List colour => MemoryImage(colour),
            _ => null,
          },
        ),
    ];
    _known = {for (final app in apps) app.id: app};
    return apps;
  }

  @override
  Future<void> launch(String id) async {
    final started = await _channel.invokeMethod<bool>('launch', {'id': id}) ?? false;
    if (!started) throw const OpenFailure('It is not installed.');
  }

  /// Presses of Home while Files is home already, which `MainActivity`
  /// hears as a new intent: one listener, as the channel has room for one.
  static Stream<void> homePresses() {
    late final StreamController<void> presses;
    presses = StreamController<void>(
      onListen: () => _home.setMethodCallHandler((call) async {
        if (call.method == 'pressed') presses.add(null);
      }),
      onCancel: () => _home.setMethodCallHandler(null),
    );
    return presses.stream;
  }
}
