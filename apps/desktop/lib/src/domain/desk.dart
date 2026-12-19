import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'client.dart';

/// Where a window is held: free, or filling the desk or a half of it.
enum Tile { none, full, left, right }

/// A window on the desk: the client, and what the shell decides about it.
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

  /// Its frame's top left on the desk, in logical pixels.
  final Offset position;

  /// Out of sight, in the panel alone. A program is never told: what is
  /// shown is the shell's business.
  final bool minimized;

  /// Where it was before it was tiled, while it is.
  final Rect? restore;

  /// Filling the desk, or a half of it.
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

/// The windows on the desktop, bottom to top, and the one being used: the
/// window manager as plain state, each change a new desk.
@immutable
class Desk {
  const Desk({this.windows = const [], this.focused, this.opened = 0});

  /// Bottom to top.
  final List<Placed> windows;

  /// The client's id of the window being used, which has the keyboard.
  final int? focused;

  /// How many windows have opened, which steps each new one down and across
  /// from the last so none opens exactly over another.
  final int opened;

  /// Where the first window opens, and how far each next one steps.
  static const origin = Offset(96, 64);
  static const step = Offset(32, 32);

  Placed? operator [](int id) {
    for (final window in windows) {
      if (window.client.id == id) return window;
    }
    return null;
  }

  /// The desk after the compositor's report: windows gone are taken off,
  /// windows known keep their place with what they now drew, and a new one
  /// opens on top, in use.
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

  /// [id] raised to the top, shown if it was minimized, and in use.
  Desk focus(int id) {
    final window = this[id];
    if (window == null) return this;
    return Desk(
      windows: [...windows.where((w) => w.client.id != id), window.copyWith(minimized: false)],
      focused: id,
      opened: opened,
    );
  }

  /// [id] out of sight, and the window under it in use.
  Desk minimize(int id) => _update(id, (w) => w.copyWith(minimized: true))._focusTopmost();

  Desk moveTo(int id, Offset position) => _update(id, (w) => w.copyWith(position: position));

  /// [id] filling the desk from [at], remembering [from] to go back to.
  Desk maximize(int id, {required Rect from, required Offset at}) => tileAs(id, Tile.full, from: from, at: at);

  /// [id] held as [tile] from [at]; where it was before it was first
  /// tiled, [from] unless it already was, is kept to go back to.
  Desk tileAs(int id, Tile tile, {required Rect from, required Offset at}) =>
      _update(id, (w) => w.copyWith(position: at, tile: tile, restore: () => w.restore ?? from));

  /// [id] back where it was before it was tiled.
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
