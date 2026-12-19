/// The frame that a frameless Klaku window draws for itself: its header, the
/// handle used to move it, and the grips used to resize it.
///
/// These are plain widgets that run on any platform. The code that hands a
/// window to the window manager lives in `gtk.dart` and is desktop only.
library;

export 'src/app_screen.dart';
export 'src/app_window.dart';
export 'src/resize_frame.dart';
export 'src/window_bar.dart';
export 'src/window_edge.dart';
export 'src/window_platform.dart';
