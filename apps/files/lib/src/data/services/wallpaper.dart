import 'package:flutter/widgets.dart';

/// The image behind home: the phone's wallpaper on Android, as set in system
/// settings. None on other platforms yet.
abstract interface class Wallpaper {
  /// The current wallpaper at screen size, or null if there's none or it can't
  /// be read.
  Future<ImageProvider?> read();

  /// Emits whenever the wallpaper changes.
  Stream<void> get changes;
}

/// No wallpaper, for the desktop, the web demo and tests.
class NoWallpaper implements Wallpaper {
  const NoWallpaper();

  @override
  Future<ImageProvider?> read() async => null;

  @override
  Stream<void> get changes => const Stream.empty();
}
