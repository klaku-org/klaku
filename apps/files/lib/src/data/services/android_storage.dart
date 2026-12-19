import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'opener.dart';

/// Android storage, from `MainActivity`: where Files keeps its data, the
/// all-files access permission, and opening files in other apps.
class AndroidStorage implements Opener {
  AndroidStorage._(this.appDir, this.sharedDir);

  static const _channel = MethodChannel('org.klaku.files/android');

  static Future<AndroidStorage> connect() async {
    final dirs = await _channel.invokeMapMethod<String, String>('dirs');
    return AndroidStorage._(Directory(dirs!['app']!), Directory(dirs['shared']!));
  }

  /// The app's private folder, inaccessible to other apps, which holds its
  /// settings.
  final Directory appDir;

  /// The root of shared storage: what file managers call internal storage.
  final Directory sharedDir;

  Future<bool> hasAccess() async => await _channel.invokeMethod<bool>('hasAllFilesAccess') ?? false;

  /// Requests access. From Android 11, opens Android's all-files access
  /// settings page, and the result arrives when the app resumes. Before that,
  /// shows the storage permission dialog, and the result is known when this
  /// returns.
  Future<void> askForAccess() => _channel.invokeMethod<void>('askAllFilesAccess');

  /// Opens the file at [path] in the app that handles it; fails if there is
  /// none. For a folder that's this file manager, which opens at it in its own
  /// task.
  @override
  Future<void> open(String path) => _channel.invokeMethod<void>('open', {'path': path});

  /// The folder this file manager was asked to open by [open], or null if it
  /// was launched as an app.
  Future<String?> folder() => _channel.invokeMethod<String>('folder');

  /// Each folder opened by [open] while the file manager is running.
  Stream<String> get folders {
    final out = StreamController<String>();
    _folders.setMethodCallHandler((call) async {
      if (call.method == 'open') out.add(call.arguments as String);
    });
    out.onCancel = () => _folders.setMethodCallHandler(null);
    return out.stream;
  }

  static const _folders = MethodChannel('org.klaku.files/folders');
}
