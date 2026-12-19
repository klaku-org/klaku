import 'dart:ui';

import 'package:flutter/foundation.dart';

/// A window of another program, as the compositor reports it: what the
/// program drew and what it asked for. Where it is on the desktop is the
/// shell's ([Desk]).
///
/// Sizes are in the program's own pixels, physical ones, which is what it
/// draws into; the shell lays out in logical pixels and divides.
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

  /// The compositor's name for it, which is also its texture's id while
  /// [live].
  final int id;
  final String title;
  final String appId;

  /// What the program last drew.
  final Size buffer;

  /// The window within [buffer]. All of it unless the program draws its
  /// own shadow round the window, as one that decorates itself does, and
  /// marks the window inside it.
  final Rect crop;

  /// Whether the shell draws its title bar: the program agreed to it. A
  /// program that never says draws its own.
  final bool serverDecorated;

  /// Whether a texture holds what it drew: false for the invented windows
  /// of the shell run on its own.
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

/// A menu, a tooltip or a list hanging from a window or from another popup.
///
/// The program placed it against its parent ([offset], from the parent's
/// window, its [Client.crop], in physical pixels); only the shell knows where
/// the parent is on the desktop, so it finishes the placing.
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

  /// The window's or popup's [Client.id] it hangs from.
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

/// A part of a window or a popup drawn on a surface of its own: a popover,
/// a video. It is drawn just above its parent, at [offset] from the
/// parent's surface (its whole buffer, not its window), in physical pixels,
/// the whole of [buffer]: it has no window geometry.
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

  /// The window's, popup's or subsurface's [Client.id] it belongs to.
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

/// Every client window, popup and subsurface, as one report: a menu and the
/// window it hangs from come in the same commit, so they are never a frame
/// apart.
@immutable
class Clients {
  const Clients({this.windows = const [], this.popups = const [], this.subsurfaces = const []});

  final List<Client> windows;

  /// Parents before children, so a submenu is placed against a menu
  /// already placed.
  final List<Popup> popups;

  /// Parents before children, as [popups].
  final List<Subsurface> subsurfaces;
}
