import 'package:flutter/widgets.dart';

/// The picture behind home: the phone's wallpaper on Android, as chosen in
/// the system's settings; none elsewhere yet.
abstract interface class Wallpaper {
  /// The picture as it is now, at the screen's size; none where there is
  /// none, or it cannot be read.
  Future<ImageProvider?> read();

  /// An event each time the picture changes.
  Stream<void> get changes;
}

/// No picture: the desktop and the web demo, and tests.
class NoWallpaper implements Wallpaper {
  const NoWallpaper();

  @override
  Future<ImageProvider?> read() async => null;

  @override
  Stream<void> get changes => const Stream.empty();
}
