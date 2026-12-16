import 'dart:io';

import 'package:flutter/services.dart';

import 'opener.dart';

/// Where Files keeps things on Android, the user's leave to use shared
/// storage, and opening a file in the app made for it, from `MainActivity`.
class AndroidStorage implements Opener {
  AndroidStorage._(this.appDir, this.sharedDir);

  static const _channel = MethodChannel('org.klaku.files/android');

  static Future<AndroidStorage> connect() async {
    final dirs = await _channel.invokeMapMethod<String, String>('dirs');
    return AndroidStorage._(Directory(dirs!['app']!), Directory(dirs['shared']!));
  }

  /// The app's own folder, which nothing else can reach: its settings.
  final Directory appDir;

  /// The top of shared storage: what a file manager calls internal storage.
  final Directory sharedDir;

  Future<bool> hasAccess() async => await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;

  /// Asks for the access: from Android 11, Android's page for all-files
  /// access, answered as the app resumes; before it, the storage permission
  /// dialog, answered when this returns.
  Future<void> askForAccess() => _channel.invokeMethod<void>('askAllFilesAccess');

  /// Hands the file at [path] to the app made for it; fails where there is
  /// none.
  @override
  Future<void> open(String path) => _channel.invokeMethod<void>('open', {'path': path});
}
