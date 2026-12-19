import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'client.dart';

/// How a window is tiled: free, filling the desk, or filling its left or right
/// half.
enum Tile { none, full, left, right }

/// A window on the desk: the client, plus what the shell decided about it.
@immutable
class Placed {
  const Placed({
    required this.client,
    required this.position,
    this.minimized = false,
    this.restore,
    this.tile = Tile.none,
  });

  final Client client;

  /// The top-left of the window frame on the desk, in logical pixels.
  final Offset position;

  /// Hidden, and listed only in the panel. The program is never told;
  /// visibility is the shell's business.
  final bool minimized;

  /// The window's frame before it was tiled, while it's tiled.
  final Rect? restore;

  /// Whether the window fills the desk or half of it.
  final Tile tile;

  bool get maximized => tile == Tile.full;
  bool get tiled => tile != Tile.none;

  Placed copyWith({Client? client, Offset? position, bool? minimized, Rect? Function()? restore, Tile? tile}) => Placed(
    client: client ?? this.client,
    position: position ?? this.position,
    minimized: minimized ?? this.minimized,
    restore: restore == null ? this.restore : restore(),
    tile: tile ?? this.tile,
  );

  @override
  bool operator ==(Object other) =>
      other is Placed &&
      other.client == client &&
      other.position == position &&
      other.minimized == minimized &&
      other.restore == restore &&
      other.tile == tile;

  @override
  int get hashCode => Object.hash(client, position, minimized, restore, tile);
}

/// The windows on the desk, bottom to top, and the focused one: the window
/// manager as plain immutable state, where every change returns a new desk.
@immutable
class Desk {
  const Desk({this.windows = const [], this.focused, this.opened = 0});

  /// Bottom to top.
  final List<Placed> windows;

  /// The client id of the focused window, which has the keyboard.
  final int? focused;

  /// How many windows have been opened, used to offset each new window down and
  /// right from the previous one, so none opens exactly on top of another.
  final int opened;

  /// Where the first window opens, and how far each subsequent one is offset.
  static const origin = Offset(96, 64);
  static const step = Offset(32, 32);

  Placed? operator [](int id) {
    for (final window in windows) {
      if (window.client.id == id) return window;
    }
    return null;
  }

  /// Applies the compositor's report: removes windows that are gone, updates
  /// known windows with their latest buffer while keeping their position, and
  /// opens new ones on top, focused.
  Desk withClients(List<Client> clients) {
    final byId = {for (final client in clients) client.id: client};
    var opened = this.opened;
    int? focused = this.focused;
    final next = [
      for (final window in windows)
        if (byId[window.client.id] case final client?) window.copyWith(client: client),
    ];
    final known = {for (final window in next) window.client.id};
    for (final client in clients) {
      if (known.contains(client.id)) continue;
      next.add(Placed(client: client, position: origin + step * (opened % 8).toDouble()));
      opened++;
      focused = client.id;
    }
    final desk = Desk(windows: next, focused: focused, opened: opened);
    return desk[focused ?? -1] == null || desk[focused!]!.minimized ? desk._focusTopmost() : desk;
  }

  /// Raises [id] to the top, unminimizes it, and focuses it.
  Desk focus(int id) {
    final window = this[id];
    if (window == null) return this;
    return Desk(
      windows: [...windows.where((w) => w.client.id != id), window.copyWith(minimized: false)],
      focused: id,
      opened: opened,
    );
  }

  /// Minimizes [id] and focuses the window below it.
  Desk minimize(int id) => _update(id, (w) => w.copyWith(minimized: true))._focusTopmost();

  Desk moveTo(int id, Offset position) => _update(id, (w) => w.copyWith(position: position));

  /// Maximizes [id] at [at], remembering [from] to restore to.
  Desk maximize(int id, {required Rect from, required Offset at}) => tileAs(id, Tile.full, from: from, at: at);

  /// Tiles [id] as [tile] at [at]. Remembers [from] to restore to, unless the
  /// window is already tiled, in which case its original frame is kept.
  Desk tileAs(int id, Tile tile, {required Rect from, required Offset at}) =>
      _update(id, (w) => w.copyWith(position: at, tile: tile, restore: () => w.restore ?? from));

  /// Restores [id] to where it was before it was tiled.
  Desk restore(int id) =>
      _update(id, (w) => w.copyWith(position: w.restore?.topLeft, restore: () => null, tile: Tile.none));

  Desk _update(int id, Placed Function(Placed) change) =>
      Desk(windows: [for (final w in windows) w.client.id == id ? change(w) : w], focused: focused, opened: opened);

  Desk _focusTopmost() {
    final shown = windows.where((w) => !w.minimized);
    return Desk(windows: windows, focused: shown.isEmpty ? null : shown.last.client.id, opened: opened);
  }

  @override
  bool operator ==(Object other) =>
      other is Desk && listEquals(other.windows, windows) && other.focused == focused && other.opened == opened;

  @override
  int get hashCode => Object.hash(Object.hashAll(windows), focused, opened);
}
