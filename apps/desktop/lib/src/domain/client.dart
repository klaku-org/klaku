import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Another program's window, as reported by the compositor: what the program
/// drew and what it requested. Its position on the desktop is decided by the
/// shell ([Desk]).
///
/// Sizes are in the program's own physical pixels, which is what it draws into.
/// The shell lays out in logical pixels and divides by the device pixel ratio.
@immutable
class Client {
  const Client({
    required this.id,
    required this.title,
    required this.buffer,
    this.appId = '',
    Rect? crop,
    this.serverDecorated = false,
    this.live = true,
  }) : crop = crop ?? Offset.zero & buffer;

  /// The compositor's id for the window, which is also its texture id while
  /// [live].
  final int id;
  final String title;
  final String appId;

  /// The size of the program's last drawn buffer.
  final Size buffer;

  /// The window's area within [buffer]. The whole buffer, unless the program
  /// draws its own drop shadow around the window (as self-decorating programs
  /// do) and marks the window area inside it.
  final Rect crop;

  /// Whether the shell draws the title bar, because the program agreed to
  /// server-side decorations. A program that never answers draws its own.
  final bool serverDecorated;

  /// Whether a texture holds the program's pixels. False for the invented
  /// windows of the standalone shell.
  final bool live;

  @override
  bool operator ==(Object other) =>
      other is Client &&
      other.id == id &&
      other.title == title &&
      other.appId == appId &&
      other.buffer == buffer &&
      other.crop == crop &&
      other.serverDecorated == serverDecorated &&
      other.live == live;

  @override
  int get hashCode => Object.hash(id, title, appId, buffer, crop, serverDecorated, live);
}

/// A menu, tooltip or dropdown attached to a window or to another popup.
///
/// The program positions it relative to its parent: [offset] from the parent's
/// window area ([Client.crop]), in physical pixels. Only the shell knows where
/// the parent is on the desktop, so it computes the final position.
@immutable
class Popup {
  const Popup({
    required this.id,
    required this.parent,
    required this.offset,
    required this.buffer,
    Rect? crop,
    this.live = true,
  }) : crop = crop ?? Offset.zero & buffer;

  final int id;

  /// The [Client.id] of the window or popup this popup is attached to.
  final int parent;
  final Offset offset;
  final Size buffer;
  final Rect crop;
  final bool live;

  @override
  bool operator ==(Object other) =>
      other is Popup &&
      other.id == id &&
      other.parent == parent &&
      other.offset == offset &&
      other.buffer == buffer &&
      other.crop == crop &&
      other.live == live;

  @override
  int get hashCode => Object.hash(id, parent, offset, buffer, crop, live);
}

/// Part of a window or popup drawn on a separate surface, such as a popover or
/// a video. Drawn directly above its parent at [offset] from the parent's
/// surface (its whole buffer, not its window area), in physical pixels. The
/// whole [buffer] is shown, since subsurfaces have no window geometry.
@immutable
class Subsurface {
  const Subsurface({
    required this.id,
    required this.parent,
    required this.offset,
    required this.buffer,
    this.live = true,
  });

  final int id;

  /// The [Client.id] of the window, popup or subsurface this belongs to.
  final int parent;
  final Offset offset;

  /// Empty while hidden.
  final Size buffer;
  final bool live;

  @override
  bool operator ==(Object other) =>
      other is Subsurface &&
      other.id == id &&
      other.parent == parent &&
      other.offset == offset &&
      other.buffer == buffer &&
      other.live == live;

  @override
  int get hashCode => Object.hash(id, parent, offset, buffer, live);
}

/// All client windows, popups and subsurfaces as one report. A menu and its
/// window arrive in the same commit, so they're never drawn a frame apart.
@immutable
class Clients {
  const Clients({this.windows = const [], this.popups = const [], this.subsurfaces = const []});

  final List<Client> windows;

  /// Parents before children, so a submenu is positioned against a menu that's
  /// already placed.
  final List<Popup> popups;

  /// Parents before children, like [popups].
  final List<Subsurface> subsurfaces;
}
