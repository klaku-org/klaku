import 'package:flutter/services.dart';
import 'package:klaku_app/klaku_app.dart' show KlakuPlatform, PlatformKind;
import 'package:klaku_connect/klaku_connect.dart';

import 'camera_scanner.dart';
import 'environment.dart';

/// Who the app is to the service: the app that runs it.
const _app = 'connect';

/// The environment for [platform]: on a phone the app runs the service
/// itself, and elsewhere it reaches the daemon.
ConnectEnvironment connectEnvironment(KlakuPlatform platform) =>
    platform.kind == PlatformKind.android ? _androidEnvironment() : _desktopEnvironment();

/// The phone's environment: the app starts the service in its foreground
/// service, then waits for its socket to answer.
ConnectEnvironment _androidEnvironment() => ConnectEnvironment(
  connect: () async {
    await const MethodChannel('org.klaku.connect/service').invokeMethod<void>('start');
    for (var tries = 0; tries < 50; tries++) {
      if (await KlakuConnect.connect(app: _app) case final connected?) return connected;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return null;
  },
  notRunning: 'The service did not start. Open the app again to try once more.',
  scanner: cameraScanner,
);

/// The desktop's environment: the `klaku-connect` daemon, started on its own.
ConnectEnvironment _desktopEnvironment() => ConnectEnvironment(
  connect: () => KlakuConnect.connect(app: _app),
  notRunning: 'Start it with klaku-connect serve, or its systemd unit.',
);
