// The windowing API is internal and experimental; this file is the one place
// that reaches past its public face, so a change there is a change here.
// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/src/widgets/_window_linux.dart';
import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';
import 'package:klaku_window/gtk.dart';
import 'window_platform.dart';

export 'window_platform.dart';

/// Real windows, through Flutter's windowing API.
///
/// Placement is the part that differs per desktop. Here it is X11 (including
/// XWayland), where any client may place itself, and plain Wayland, where no
/// client may and positions are simply not kept. A desktop that can be asked
/// some other way — a GNOME Shell extension, a KWin script — is another
/// implementation of this, and nothing above it changes.
WindowPlatform nativeWindowPlatform() =>
    Platform.isLinux ? _GtkPlatform(canPlace: Gtk.isX11) : const _PlainPlatform();

/// Every native platform shows its windows the same way: each a view of its own.
abstract class _NativePlatform implements WindowPlatform {
  const _NativePlatform();

  @override
  Widget present(List<PresentedWindow> windows) => ViewCollection(
        views: [
          for (final (:key, :window, :child) in windows)
            RegularWindow(key: key, controller: (window as _NativeWindow).controller, child: child),
        ],
      );
}

class _GtkPlatform extends _NativePlatform {
  _GtkPlatform({required this.canPlace});

  /// Whether this desktop lets the app say where its windows go.
  final bool canPlace;

  @override
  bool get frameless => true;

  @override
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  }) {
    // Built directly rather than through the owner, which has no way to ask
    // for an undecorated window. Under GNOME that is all it takes. KDE and
    // COSMIC answer `set_decorated(false)` with a title bar of their own; the
    // fix is an empty GTK title bar, which has to go in before the window is
    // realized, and this constructor realizes it before returning. Not done
    // yet.
    final controller = RegularWindowControllerLinux(
      owner: WidgetsBinding.instance.windowingOwner as WindowingOwnerLinux,
      delegate: _CloseHandler(onCloseRequested),
      size: size,
      title: title,
      decorated: false,
    );
    return _GtkWindow(controller, canPlace: canPlace);
  }
}

/// macOS and Windows until they have their own: system frames, and the
/// system's choice of where windows go.
class _PlainPlatform extends _NativePlatform {
  const _PlainPlatform();

  @override
  bool get frameless => false;

  @override
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  }) =>
      _NativeWindow(RegularWindowController(size: size, title: title, delegate: _CloseHandler(onCloseRequested)));
}

class _NativeWindow implements PlatformWindow {
  _NativeWindow(this.controller);

  final RegularWindowController controller;

  @override
  Size get contentSize => controller.contentSize;

  @override
  Offset? get position => null;

  @override
  bool get isActive => controller.isActivated;

  @override
  void setTitle(String title) => controller.setTitle(title);

  @override
  void activate() => controller.activate();

  @override
  void moveTo(Offset position) {}

  @override
  void beginMove() {}

  @override
  void beginResize(WindowEdge edge) {}

  @override
  void destroy() => controller.destroy();

  @override
  void addListener(VoidCallback listener) => controller.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => controller.removeListener(listener);
}

class _GtkWindow extends _NativeWindow {
  _GtkWindow(super.controller, {required this.canPlace});

  final bool canPlace;

  ffi.Pointer<ffi.Void> get _handle => (controller as WindowControllerLinux).windowHandle;

  @override
  Offset? get position => canPlace ? Gtk.position(_handle) : null;

  @override
  void moveTo(Offset position) {
    if (canPlace) Gtk.move(_handle, position);
  }

  @override
  void beginMove() => Gtk.beginMove(_handle);

  @override
  void beginResize(WindowEdge edge) => Gtk.beginResize(_handle, edge);
}

/// Routes the window manager's close (Alt+F4, the dock) through the same path
/// as the window's own close button.
class _CloseHandler with RegularWindowControllerDelegate {
  _CloseHandler(this.onClose);

  final VoidCallback onClose;

  @override
  void onWindowCloseRequested(RegularWindowController controller) => onClose();
}
