import 'package:flutter/widgets.dart';

import '../../domain/app.dart';
import 'android.g.dart';
import 'android_activity.dart';
import 'app_source.dart';
import 'opener.dart';

/// The phone's apps, from `MainActivity`, which queries Android's
/// `LauncherApps` and renders their icons to images. Also reports Home button
/// presses while Files is the home screen.
class AndroidApps implements AppSource {
  AndroidApps({AppsApi? api}) : _api = api ?? AppsApi();

  final AppsApi _api;

  @override
  Stream<void> get changes => _api.appsChanges();

  var _known = const <String, InstalledApp>{};

  /// The app with [id] as last read, or null before the apps are read or if it
  /// isn't installed. Used to draw a pinned app's icon.
  InstalledApp? known(String id) => _known[id];

  @override
  Future<List<InstalledApp>> apps() async {
    final apps = [
      for (final app in await _api.apps())
        InstalledApp(
          id: app.id,
          label: app.label,
          image: MemoryImage(app.icon),
          tinted: app.themed,
          colourImage: switch (app.colour) {
            final colour? => MemoryImage(colour),
            null => null,
          },
        ),
    ];
    _known = {for (final app in apps) app.id: app};
    return apps;
  }

  @override
  Future<void> launch(String id) async {
    if (!await _api.launch(id)) throw const OpenFailure('It is not installed.');
  }

  /// Home button presses while Files is already the home screen, which
  /// `MainActivity` receives as new intents.
  static Stream<void> homePresses() => AndroidActivity.instance.homePresses;
}
