import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../domain/app.dart';
import 'app_source.dart';
import 'opener.dart';

/// The phone's apps, from a channel to `MainActivity`, which queries Android's
/// `LauncherApps` and renders their icons to images. Also reports Home button
/// presses while Files is the home screen.
class AndroidApps implements AppSource {
  static const _channel = MethodChannel('org.klaku.files/apps');
  static const _changes = EventChannel('org.klaku.files/apps/changes');
  static const _home = MethodChannel('org.klaku.files/home');

  @override
  Stream<void> get changes => _changes.receiveBroadcastStream();

  var _known = const <String, InstalledApp>{};

  /// The app with [id] as last read, or null before the apps are read or if it
  /// isn't installed. Used to draw a pinned app's icon.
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

  /// Home button presses while Files is already the home screen, which
  /// `MainActivity` receives as new intents. Supports only one listener, since
  /// the channel only has one handler.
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
