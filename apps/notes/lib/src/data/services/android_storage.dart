import 'dart:io';

import 'package:flutter/services.dart';

/// Android storage, from `MainActivity`: where the app keeps its data, and the
/// permission to keep notes in shared storage.
///
/// Notes go where the user and their sync app can find them, `Documents/Notes`
/// by default, which requires all-files access (the storage permission before
/// Android 11). Settings and layout stay in the app's private folder, under
/// `klaku/notes` as on the desktop.
class AndroidStorage {
  AndroidStorage._(this.appDir, this.sharedDir);

  static const _channel = MethodChannel('org.klaku.notes/storage');

  static Future<AndroidStorage> open() async {
    final dirs = await _channel.invokeMapMethod<String, String>('dirs');
    return AndroidStorage._(Directory(dirs!['app']!), Directory(dirs['shared']!));
  }

  /// The app's private folder, inaccessible to other apps.
  final Directory appDir;

  /// The root of shared storage: what file managers call internal storage.
  final Directory sharedDir;

  Directory get config => Directory('${appDir.path}/config/klaku/notes');
  Directory get state => Directory('${appDir.path}/state/klaku/notes');

  Directory get defaultNotesDir => Directory('${sharedDir.path}/Documents/Notes');

  Future<bool> hasAccess() async => await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;

  /// Requests access. From Android 11, opens Android's all-files access
  /// settings page, and the result arrives when the app resumes. Before that,
  /// shows the storage permission dialog, and the result is known when this
  /// returns.
  Future<void> askForAccess() => _channel.invokeMethod<void>('askAllFilesAccess');
}
