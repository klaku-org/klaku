import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';

/// Where the app's windows come from: real windows on the desktop
/// ([nativeWindowPlatform]), or windows drawn on a desk in a web page.
abstract interface class WindowPlatform {
  /// Whether windows come without a frame, so what is in them has to offer its
  /// own way to move, resize and close.
  bool get frameless;

  /// A new window in [role]. [onCloseRequested] is the platform's own close:
  /// Alt+F4, the dock.
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  });

  /// Shows each of [windows] with its content in it.
  Widget present(List<PresentedWindow> windows);
}

/// What a window is to its app, which is what a window manager places it by.
enum WindowRole {
  /// The app's own window: in Klaku Notes, the list.
  main,

  /// A window of tools beside the work: the settings.
  utility,

  /// A window onto one piece of work: a note.
  document,
}

/// A window and what is in it, for [WindowPlatform.present].
typedef PresentedWindow = ({Key key, PlatformWindow window, Widget child});

/// One window, as the platform has it. Tells its listeners when it moves,
/// changes size, or gains or loses focus.
abstract interface class PlatformWindow implements Listenable {
  Size get contentSize;

  /// The window's position, or null where the platform does not report
  /// it, as under Wayland.
  Offset? get position;

  /// Whether this is the window being worked in.
  bool get isActive;

  void setTitle(String title);

  /// Brings the window up and gives it focus.
  void activate();

  /// Puts the window at [position], where the platform lets an app do that.
  void moveTo(Offset position);

  /// Hands the window to the window manager to follow the pointer.
  void beginMove();

  /// Hands the window to the window manager to be resized from [edge].
  void beginResize(WindowEdge edge);

  void destroy();
}
