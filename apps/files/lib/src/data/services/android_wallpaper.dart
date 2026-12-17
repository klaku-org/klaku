import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'wallpaper.dart';

/// The phone's wallpaper, over a channel to `HomeActivity`, which asks
/// Android's `WallpaperManager` for it, drawn to the screen's size there; it
/// can, as Files has the use of shared storage.
class AndroidWallpaper implements Wallpaper {
  static const _channel = MethodChannel('org.klaku.files/wallpaper');
  static const _changes = EventChannel('org.klaku.files/wallpaper/changes');

  @override
  Future<ImageProvider?> read() async {
    final bytes = await _channel.invokeMethod<Uint8List>('read');
    return bytes == null ? null : MemoryImage(bytes);
  }

  @override
  Stream<void> get changes => _changes.receiveBroadcastStream();
}
