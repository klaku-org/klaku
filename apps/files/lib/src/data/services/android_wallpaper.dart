import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'wallpaper.dart';

/// The phone's wallpaper, from a channel to `HomeActivity`, which reads it from
/// Android's `WallpaperManager` scaled to the screen size. Reading it requires
/// the shared storage access Files already has.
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
