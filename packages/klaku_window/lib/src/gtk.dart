import 'dart:ffi' as ffi;

import 'window_edge.dart';

/// GTK calls that Flutter doesn't make for us, on the `GtkWindow*` the runner
/// opened ([applicationWindow]).
///
/// The runner has already loaded GTK into the process, so symbols are looked up
/// in the process rather than in a library of our own.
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
  /// the compositor takes over the pointer, and Flutter receives no more of the
  /// gesture.
  static void beginMove(ffi.Pointer<ffi.Void> window) => _beginMoveDrag(window, _primaryButton, 0, 0, 0);

  /// Like [beginMove], but resizes from one of the window's edges or corners.
  static void beginResize(ffi.Pointer<ffi.Void> window, WindowEdge edge) =>
      _beginResizeDrag(window, edge.index, _primaryButton, 0, 0, 0);

  /// Closes the window the way the window manager's close does, by emitting its
  /// `delete-event`.
  static void close(ffi.Pointer<ffi.Void> window) => _close(window);

  /// The window opened by the runner's `GtkApplication`, for single-window
  /// apps: the first entry in the application's window list (a `GList` whose
  /// first field is the window). Null if there is none.
  static ffi.Pointer<ffi.Void>? applicationWindow() {
    final application = _defaultApplication();
    if (application == ffi.nullptr) return null;
    final windows = _applicationWindows(application);
    if (windows == ffi.nullptr) return null;
    return windows.cast<ffi.Pointer<ffi.Void>>().value;
  }

  /// klaku_window's own native library (`linux/see_through.cc`), bundled with
  /// the app.
  static final _own = ffi.DynamicLibrary.open('libklaku_window.so');

  static final _seeThrough = _own
      .lookupFunction<ffi.Int Function(ffi.Pointer<ffi.Void>), int Function(ffi.Pointer<ffi.Void>)>(
        'klaku_window_see_through',
      );

  /// Makes [window] transparent where the app draws nothing, if the compositor
  /// blurs what is behind it (Wayland's ext-background-effect-v1, supported by
  /// KDE but not GNOME). Returns whether it did. Calling it again returns the
  /// same result.
  ///
  /// This doesn't change the window's visual: on Wayland every window already
  /// has an alpha channel, but it's filled black under the app unless the
  /// effect is applied.
  static bool seeThrough(ffi.Pointer<ffi.Void> window) => _seeThrough(window) != 0;
}
