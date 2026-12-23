import 'package:flutter/widgets.dart';

import 'android.g.dart';
import 'wallpaper.dart';

/// The phone's wallpaper, from `HomeActivity`, which reads it from Android's
/// `WallpaperManager` scaled to the screen size. Reading it requires the shared
/// storage access Files already has.
class AndroidWallpaper implements Wallpaper {
  AndroidWallpaper({WallpaperApi? api}) : _api = api ?? WallpaperApi();

  final WallpaperApi _api;

  @override
  Future<ImageProvider?> read() async {
    final bytes = await _api.read();
    return bytes == null ? null : MemoryImage(bytes);
  }

  @override
  Stream<void> get changes => _api.wallpaperChanges();
}
