import 'dart:io';

import 'package:flutter/services.dart';

/// The folder the keyboard keeps its own files in: on Android, the app's
/// private files folder, which Android neither backs up nor shows to other
/// apps; elsewhere `klaku/keyboard` in the config folder, beside Notes'
/// `klaku/notes`.
Future<String> keyboardDir({required bool android}) async {
  if (android) return (await const MethodChannel('org.klaku.keyboard/dir').invokeMethod<String>('dir'))!;
  final env = Platform.environment;
  final config = env['XDG_CONFIG_HOME'] ?? '${env['HOME'] ?? '.'}/.config';
  return '$config/klaku/keyboard';
}
