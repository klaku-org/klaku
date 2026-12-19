import 'package:flutter/widgets.dart';

import 'window_edge.dart';

/// Where an app that opens many windows, as Klaku Notes opens one per note,
/// gets them: the system's own windows on a desktop, or windows a shell
/// hosts in its own tree, as Klaku Desktop does in a web page.
abstract interface class WindowPlatform {
  /// Whether windows have no system frame, so their content must provide its
  /// own ways to move, resize and close them.
  bool get frameless;

  /// Creates a window with [role]. [onCloseRequested] handles the platform's
  /// own close (Alt+F4, the dock).
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  });

  /// Shows each of [windows] with its content.
  Widget present(List<PresentedWindow> windows);
}

/// A window's role in the app, which window managers use to place it.
enum WindowRole {
  /// The app's main window, such as a list of what it holds.
  main,

  /// A tool window next to the work, such as the settings.
  utility,

  /// A window showing one piece of work, such as a note.
  document,
}

/// A window and its content, for [WindowPlatform.present].
typedef PresentedWindow = ({Key key, PlatformWindow window, Widget child});

/// One window, as the platform provides it. Notifies listeners when it moves,
/// resizes, or gains or loses focus.
abstract interface class PlatformWindow implements Listenable {
  Size get contentSize;

  /// The window's position, or null where the platform does not report
  /// it, as under Wayland.
  Offset? get position;

  /// Whether this is the focused window.
  bool get isActive;

  void setTitle(String title);

  /// Raises the window and gives it focus.
  void activate();

  /// Moves the window to [position], where the platform allows apps to do that.
  void moveTo(Offset position);

  /// Hands the window to the window manager to follow the pointer.
  void beginMove();

  /// Hands the window to the window manager to resize from [edge].
  void beginResize(WindowEdge edge);

  void destroy();
}
