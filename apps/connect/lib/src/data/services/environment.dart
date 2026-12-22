import 'package:klaku_connect/klaku_connect.dart';

/// Everything Klaku Connect depends on that differs by platform: how it
/// reaches the service, and what to say when none answers. Android's and the
/// desktop's are made in `native_environment.dart`.
class ConnectEnvironment {
  const ConnectEnvironment({required this.connect, required this.notRunning});

  /// Reaches the service, starting it first where the app runs it (on a
  /// phone), or answers null when none answers.
  final Future<KlakuConnect?> Function() connect;

  /// What a person is told to do when no service answers.
  final String notRunning;
}
