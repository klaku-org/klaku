import 'app_window_none.dart' if (dart.library.ffi) 'app_window_native.dart' as platform;
import 'resize_frame.dart' show ResizeFrame;
import 'window_bar.dart' show WindowTitle;
import 'window_edge.dart';

/// An app's single main window, as opened by its runner, which the app moves,
/// resizes and closes from the frame it draws itself.
///
/// On Linux the window is frameless when the runner opens it undecorated, as
/// Klaku Calculator does. Elsewhere the system frame handles all of this, or
/// there is no window as such (phone, web). Apps with several windows, such as
/// Klaku Notes, get them from their own window platform instead.
abstract interface class AppWindow {
  /// The window this app runs in.
  static final AppWindow current = platform.appWindow();

  /// Whether the window has no system frame, so the app must draw its own: a
  /// [WindowTitle] to move and close it, and a [ResizeFrame].
  bool get frameless;

  /// Makes the window transparent wherever the app draws nothing, showing the
  /// desktop behind it blurred by the compositor. Where the compositor can't
  /// blur (GNOME, X11), the window stays opaque.
  ///
  /// Returns whether the window is transparent, which is the value to use for
  /// `KApp.seeThrough`. Calling it again returns the same result.
  bool makeSeeThrough();

  /// Hands the window to the window manager to follow the pointer. Call on
  /// pointer down.
  void beginMove();

  /// Hands the window to the window manager to resize from [edge].
  void beginResize(WindowEdge edge);

  /// Closes the window, as the window manager's close button would.
  void close();
}

/// A window with a system frame, or no window at all. Every method is a no-op.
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
