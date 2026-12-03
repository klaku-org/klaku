// The windowing API is internal and experimental; this file is the one place
// that reaches past its public face, so a change there is a change here.
// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:io';

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/src/widgets/_window_linux.dart';
import 'package:flutter/widgets.dart';

import 'gtk.dart';
import 'note_host.dart';

/// Everything a note window needs from the platform that Flutter's windowing
/// API does not give it: no frame, moving and resizing itself without one,
/// and saying and choosing where it is.
///
/// Placement is the part that differs per desktop. Here it is X11 (including
/// XWayland), where any client may place itself, and plain Wayland, where no
/// client may and positions are simply not kept. A desktop that can be asked
/// some other way — a GNOME Shell extension, a KWin script — is another
/// implementation of this, and nothing above it changes.
abstract class WindowPlatform {
  factory WindowPlatform.current() {
    if (Platform.isLinux) return _GtkPlatform(canPlace: Gtk.isX11);
    return const _PlainPlatform();
  }

  /// Whether [positionOf] and [moveTo] do anything.
  bool get canPlace;

  /// A window for a note: undecorated where the note can draw its own frame.
  RegularWindowController createNoteWindow({
    required Size size,
    required String title,
    required RegularWindowControllerDelegate delegate,
  });

  /// Whether note windows come without a frame, so the note has to offer its
  /// own way to move and resize.
  bool get frameless;

  void beginMove(RegularWindowController window);
  void beginResize(RegularWindowController window, NoteEdge edge);

  Offset? positionOf(RegularWindowController window);
  void moveTo(RegularWindowController window, Offset position);
}

class _GtkPlatform implements WindowPlatform {
  _GtkPlatform({required this.canPlace});

  @override
  final bool canPlace;

  @override
  bool get frameless => true;

  @override
  RegularWindowController createNoteWindow({
    required Size size,
    required String title,
    required RegularWindowControllerDelegate delegate,
  }) {
    // Built directly rather than through the owner, which has no way to ask
    // for an undecorated window. Under GNOME that is all it takes. KDE and
    // COSMIC answer `set_decorated(false)` with a title bar of their own; the
    // fix is an empty GTK title bar, which has to go in before the window is
    // realized, and this constructor realizes it before returning. Not done
    // yet.
    return RegularWindowControllerLinux(
      owner: WidgetsBinding.instance.windowingOwner as WindowingOwnerLinux,
      delegate: delegate,
      size: size,
      title: title,
      decorated: false,
    );
  }

  static WindowControllerLinux _gtk(RegularWindowController window) => window as WindowControllerLinux;

  @override
  void beginMove(RegularWindowController window) => Gtk.beginMove(_gtk(window).windowHandle);

  @override
  void beginResize(RegularWindowController window, NoteEdge edge) =>
      Gtk.beginResize(_gtk(window).windowHandle, edge);

  @override
  Offset? positionOf(RegularWindowController window) => canPlace ? Gtk.position(_gtk(window).windowHandle) : null;

  @override
  void moveTo(RegularWindowController window, Offset position) {
    if (canPlace) Gtk.move(_gtk(window).windowHandle, position);
  }
}

/// macOS and Windows until they have their own: system frames, and the
/// system's choice of where windows go.
class _PlainPlatform implements WindowPlatform {
  const _PlainPlatform();

  @override
  bool get canPlace => false;

  @override
  bool get frameless => false;

  @override
  RegularWindowController createNoteWindow({
    required Size size,
    required String title,
    required RegularWindowControllerDelegate delegate,
  }) =>
      RegularWindowController(size: size, title: title, delegate: delegate);

  @override
  void beginMove(RegularWindowController window) {}

  @override
  void beginResize(RegularWindowController window, NoteEdge edge) {}

  @override
  Offset? positionOf(RegularWindowController window) => null;

  @override
  void moveTo(RegularWindowController window, Offset position) {}
}

/// A note shown in a desktop window of its own.
class WindowNoteHost implements NoteHost {
  WindowNoteHost(this.window, this.platform);

  final RegularWindowController window;
  final WindowPlatform platform;

  @override
  bool get isActive => window.isActivated;

  @override
  bool get canDrag => platform.frameless;

  @override
  void beginMove(BuildContext context) => platform.beginMove(window);

  @override
  void beginResize(BuildContext context, NoteEdge edge) => platform.beginResize(window, edge);

  @override
  void setTitle(String title) => window.setTitle(title);

  @override
  void addListener(VoidCallback listener) => window.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => window.removeListener(listener);
}
