import 'dart:io';

import 'package:flutter/services.dart';

import 'android.g.dart';
import 'android_activity.dart';
import 'opener.dart';

/// Android storage, from `MainActivity`: where Files keeps its data, the
/// all-files access permission, and opening files in other apps.
class AndroidStorage implements Opener {
  AndroidStorage._(this._api, this.appDir, this.sharedDir);

  static Future<AndroidStorage> connect({StorageApi? api}) async {
    final storage = api ?? StorageApi();
    final dirs = await storage.dirs();
    return AndroidStorage._(storage, Directory(dirs.app), Directory(dirs.shared));
  }

  final StorageApi _api;

  /// The app's private folder, inaccessible to other apps, which holds its
  /// settings.
  final Directory appDir;

  /// The root of shared storage: what file managers call internal storage.
  final Directory sharedDir;

  Future<bool> hasAccess() => _api.hasAllFilesAccess();

  /// Requests access. From Android 11, opens Android's all-files access
  /// settings page, and the result arrives when the app resumes. Before that,
  /// shows the storage permission dialog, and the result is known when this
  /// returns.
  Future<void> askForAccess() => _api.askAllFilesAccess();

  /// Opens the file at [path] in the app that handles it; fails if there is
  /// none. For a folder that's this file manager, which opens at it in its own
  /// task.
  @override
  Future<void> open(String path) async {
    try {
      await _api.open(path);
    } on PlatformException catch (e) {
      throw OpenFailure(e.message ?? e.code);
    }
  }

  /// The folder this file manager was asked to open by [open], or null if it
  /// was launched as an app.
  Future<String?> folder() => _api.folder();

  /// Each folder opened by [open] while the file manager is running.
  Stream<String> get folders => AndroidActivity.instance.folders;
}
