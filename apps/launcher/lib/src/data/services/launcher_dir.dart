import 'dart:io';

import 'package:flutter/services.dart';

/// The folder the launcher keeps its own files in: on Android, the app's
/// files folder, which `MainActivity` says; elsewhere `klaku/launcher` in the
/// config folder, beside Notes' `klaku/notes`.
Future<String> launcherDir({required bool android}) async {
  if (android) return (await const MethodChannel('org.klaku.launcher/apps').invokeMethod<String>('dir'))!;
  final env = Platform.environment;
  final config = env['XDG_CONFIG_HOME'] ?? '${env['HOME'] ?? '.'}/.config';
  return '$config/klaku/launcher';
}
