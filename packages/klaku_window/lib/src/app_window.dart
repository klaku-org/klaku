import 'app_window_none.dart' if (dart.library.ffi) 'app_window_native.dart' as platform;
import 'resize_frame.dart' show ResizeFrame;
import 'window_bar.dart' show WindowTitle;
import 'window_edge.dart';

/// The one window of an app that has one, as its runner opened it, for the
/// app to move, resize and close from the frame it draws itself.
///
/// Frameless on Linux, for an app whose runner opens its window
/// undecorated, as Klaku Calculator's does; elsewhere the system's frame
/// does all this, or there is no window to speak of, on a phone or the web.
/// An app of many windows has those from its own window platform instead,
/// as Klaku Notes does.
abstract interface class AppWindow {
  /// The window this app runs in.
  static final AppWindow current = platform.appWindow();

  /// Whether the window comes without a frame, so the app has to draw its
  /// own: a [WindowTitle] to move and close it by, a [ResizeFrame].
  bool get frameless;

  /// Makes the window clear where the app draws nothing, the desktop behind
  /// it showing there, blurred by the compositor; where it does not blur
  /// (GNOME, X11), the window is left opaque. Says whether it is clear:
  /// what `KApp.seeThrough` is to be. Asked again, the same answer.
  bool makeSeeThrough();

  /// Hands the window to the window manager to follow the pointer. Call on
  /// pointer down.
  void beginMove();

  /// Hands the window to the window manager to be resized from [edge].
  void beginResize(WindowEdge edge);

  /// Closes the window, as the window manager's own close would.
  void close();
}

/// A window with the system's frame, or none at all: nothing for the app to
/// do.
class FramedWindow implements AppWindow {
  const FramedWindow();

  @override
  bool get frameless => false;

  @override
  bool makeSeeThrough() => false;

  @override
  void beginMove() {}

  @override
  void beginResize(WindowEdge edge) {}

  @override
  void close() {}
}
