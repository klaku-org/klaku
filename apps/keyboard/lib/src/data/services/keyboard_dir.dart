import 'dart:io';

import 'package:flutter/services.dart';
import 'package:klaku_app/klaku_app.dart' show configHome;

/// The folder where the keyboard stores its own files: on Android, the app's
/// private files folder, which Android neither backs up nor exposes to other
/// apps; elsewhere `klaku/keyboard` in the config folder, next to Notes'
/// `klaku/notes`.
Future<String> keyboardDir({required bool android}) async {
  if (android) return (await const MethodChannel('org.klaku.keyboard/dir').invokeMethod<String>('dir'))!;
  return '${configHome(Platform.environment)}/klaku/keyboard';
}
