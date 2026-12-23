import 'package:flutter/widgets.dart';
import 'package:klaku_connect/klaku_connect.dart';

import '../../domain/camera.dart';
import '../../domain/service.dart';

/// A camera's preview that reads QR codes: it calls `onCode` with each
/// code's text as it sees it, and `onError` with why the camera cannot be
/// used.
typedef Scanner = Widget Function({required ValueChanged<String> onCode, required ValueChanged<CameraProblem> onError});

/// Everything Klaku Connect depends on that differs by platform: how it
/// reaches the service, what to say when none answers, and the camera, where
/// there is one to scan with. Android's and the desktop's are made in
/// `native_environment.dart`.
class ConnectEnvironment {
  const ConnectEnvironment({required this.connect, required this.service, this.scanner});

  /// Reaches the service, starting it first where the app runs it (on a
  /// phone), or answers null when none answers.
  final Future<KlakuConnect?> Function() connect;

  /// How the service runs here, which says what a person is told to do when
  /// it does not answer.
  final ServiceRun service;

  /// Reads another device's invitation from its QR code, or null where the
  /// app has no camera to scan with, which leaves scanning out.
  final Scanner? scanner;
}
