import 'dart:io';

import 'app_window.dart';
import 'gtk.dart';
import 'window_edge.dart';

/// Frameless on Linux. macOS and Windows keep the system frame, and phones have
/// no window frame at all.
AppWindow appWindow() => Platform.isLinux ? const _GtkAppWindow() : const FramedWindow();

/// The window opened by the runner's GtkApplication, controlled through GTK.
class _GtkAppWindow implements AppWindow {
  const _GtkAppWindow();

  @override
  bool get frameless => true;

  @override
  bool makeSeeThrough() {
    final window = Gtk.applicationWindow();
    return window != null && Gtk.seeThrough(window);
  }

  @override
  void beginMove() {
    if (Gtk.applicationWindow() case final window?) Gtk.beginMove(window);
  }

  @override
  void beginResize(WindowEdge edge) {
    if (Gtk.applicationWindow() case final window?) Gtk.beginResize(window, edge);
  }

  @override
  void close() {
    if (Gtk.applicationWindow() case final window?) Gtk.close(window);
  }
}
