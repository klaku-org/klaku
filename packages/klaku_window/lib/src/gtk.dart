import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:ui';

import 'package:ffi/ffi.dart';

import 'window_edge.dart';

/// The GTK calls Flutter does not make for us, on a `GtkWindow*`: from
/// `WindowControllerLinux.windowHandle`, or the runner's, from
/// [applicationWindow].
///
/// GTK is already loaded into the process by the runner, so the symbols are
/// looked up there rather than in a library of our own.
abstract final class Gtk {
  static final _lib = ffi.DynamicLibrary.process();

  static final _beginMoveDrag = _lib
      .lookupFunction<
        ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Int, ffi.Int, ffi.Int, ffi.Uint32),
        void Function(ffi.Pointer<ffi.Void>, int, int, int, int)
      >('gtk_window_begin_move_drag');

  static final _beginResizeDrag = _lib
      .lookupFunction<
        ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Int, ffi.Int, ffi.Int, ffi.Int, ffi.Uint32),
        void Function(ffi.Pointer<ffi.Void>, int, int, int, int, int)
      >('gtk_window_begin_resize_drag');

  static final _move = _lib
      .lookupFunction<
        ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Int, ffi.Int),
        void Function(ffi.Pointer<ffi.Void>, int, int)
      >('gtk_window_move');

  static final _getPosition = _lib
      .lookupFunction<
        ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Int>, ffi.Pointer<ffi.Int>),
        void Function(ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Int>, ffi.Pointer<ffi.Int>)
      >('gtk_window_get_position');

  static final _close = _lib
      .lookupFunction<ffi.Void Function(ffi.Pointer<ffi.Void>), void Function(ffi.Pointer<ffi.Void>)>(
        'gtk_window_close',
      );

  static final _defaultApplication = _lib
      .lookupFunction<ffi.Pointer<ffi.Void> Function(), ffi.Pointer<ffi.Void> Function()>('g_application_get_default');

  static final _applicationWindows = _lib
      .lookupFunction<
        ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>),
        ffi.Pointer<ffi.Void> Function(ffi.Pointer<ffi.Void>)
      >('gtk_application_get_windows');

  // On Wayland GTK finds the serial of the press that started this itself,
  // and under X11 a zero timestamp means "now", so neither the pointer
  // position nor a time has to be passed through from Flutter.
  static const _primaryButton = 1;

  /// Hands the window to the compositor to be dragged. Call on pointer down:
  /// the compositor takes the pointer from there, and Flutter sees no more of
  /// the gesture.
  static void beginMove(ffi.Pointer<ffi.Void> window) => _beginMoveDrag(window, _primaryButton, 0, 0, 0);

  /// The same, from one of the window's edges or corners.
  static void beginResize(ffi.Pointer<ffi.Void> window, WindowEdge edge) =>
      _beginResizeDrag(window, edge.index, _primaryButton, 0, 0, 0);

  /// Closes the window as the window manager's close does, through its
  /// `delete-event`.
  static void close(ffi.Pointer<ffi.Void> window) => _close(window);

  /// The window the runner's `GtkApplication` opened, for an app that has
  /// one window: the first in the application's list, a `GList` whose first
  /// field is the window. Null if it has none.
  static ffi.Pointer<ffi.Void>? applicationWindow() {
    final application = _defaultApplication();
    if (application == ffi.nullptr) return null;
    final windows = _applicationWindows(application);
    if (windows == ffi.nullptr) return null;
    return windows.cast<ffi.Pointer<ffi.Void>>().value;
  }

  static void move(ffi.Pointer<ffi.Void> window, Offset position) =>
      _move(window, position.dx.round(), position.dy.round());

  static Offset position(ffi.Pointer<ffi.Void> window) {
    final x = calloc<ffi.Int>(), y = calloc<ffi.Int>();
    try {
      _getPosition(window, x, y);
      return Offset(x.value.toDouble(), y.value.toDouble());
    } finally {
      calloc
        ..free(x)
        ..free(y);
    }
  }

  /// klaku_window's own native code (`linux/see_through.cc`), bundled with
  /// the app.
  static final _own = ffi.DynamicLibrary.open('libklaku_window.so');

  static final _seeThrough = _own
      .lookupFunction<ffi.Int Function(ffi.Pointer<ffi.Void>), int Function(ffi.Pointer<ffi.Void>)>(
        'klaku_window_see_through',
      );

  /// Makes [window] see-through where the app draws nothing, if the
  /// compositor blurs what is behind it (Wayland's
  /// ext-background-effect-v1: KDE's, not GNOME's); says whether it is.
  /// Asked again, the same answer. Not the window's visual: on Wayland
  /// every window has an alpha channel, and is filled black under the app
  /// all the same.
  static bool seeThrough(ffi.Pointer<ffi.Void> window) => _seeThrough(window) != 0;

  /// Whether GTK is talking X11 (including XWayland) rather than Wayland.
  ///
  /// Read from the environment GTK chose its backend from. Under Wayland
  /// `gtk_window_move` is ignored and `gtk_window_get_position` answers 0,0,
  /// so the difference decides whether positions mean anything.
  static bool get isX11 {
    final env = Platform.environment;
    final backend = env['GDK_BACKEND'];
    if (backend != null && backend.isNotEmpty) return backend.split(',').first == 'x11';
    return (env['WAYLAND_DISPLAY'] ?? '').isEmpty;
  }
}
