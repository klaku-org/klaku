import 'dart:io';

import 'package:flutter/services.dart';

/// Where the app keeps things on Android, and the user's leave to keep notes
/// in shared storage, from `MainActivity`.
///
/// Notes go where the user and their sync app can find them, `Documents/Notes`
/// by default, which takes all-files access (the storage permission before
/// Android 11). Settings and layout stay in the app's own folder, in
/// `klaku/notes` as on the desktop.
class AndroidStorage {
  AndroidStorage._(this.appDir, this.sharedDir);

  static const _channel = MethodChannel('org.klaku.notes/storage');

  static Future<AndroidStorage> open() async {
    final dirs = await _channel.invokeMapMethod<String, String>('dirs');
    return AndroidStorage._(Directory(dirs!['app']!), Directory(dirs['shared']!));
  }

  /// The app's own folder, which nothing else can reach.
  final Directory appDir;

  /// The top of shared storage: what a file manager calls internal storage.
  final Directory sharedDir;

  Directory get config => Directory('${appDir.path}/config/klaku/notes');
  Directory get state => Directory('${appDir.path}/state/klaku/notes');

  Directory get defaultNotesDir => Directory('${sharedDir.path}/Documents/Notes');

  Future<bool> hasAccess() async => await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;

  /// Asks for the access: from Android 11, Android's page for all-files
  /// access, answered as the app resumes; before it, the storage permission
  /// dialog, answered when this returns.
  Future<void> askForAccess() => _channel.invokeMethod<void>('askAllFilesAccess');
}
