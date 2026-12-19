import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show AxisDirection;
import 'package:klaku_window/klaku_window.dart';

import '../../data/services/environment.dart';
import '../../data/services/window_source.dart';
import '../../domain/client.dart';
import '../../domain/desk.dart';
import 'desktop_state.dart';

/// The desktop's windows: the compositor's report made a [Desk], what the
/// person does to them made requests, and a window followed as it is
/// moved or resized.
class DesktopViewModel extends ChangeNotifier {
  DesktopViewModel(DesktopEnvironment environment, {double Function()? ratio, DateTime Function()? clock})
    : _source = environment.windows,
      _ratio = ratio ?? (() => PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1),
      _clock = clock ?? DateTime.now {
    _source.clients.addListener(_onClients);
    _moves = _source.moveRequests.listen(onMoveStart);
    _resizes = _source.resizeRequests.listen((request) => onResizeStart(request.$1, request.$2));
    _now = _clock();
    // klaku: how often the panel's clock looks at the time, not a motion
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
    _onClients();
  }

  final WindowSource _source;
  final double Function() _ratio;
  final DateTime Function() _clock;
  late final StreamSubscription<int> _moves;
  late final StreamSubscription<(int, WindowEdge)> _resizes;
  late final Timer _ticker;

  Desk _desk = const Desk();
  Size _deskSize = const Size(1280, 760);
  _Grab? _grab;

  /// Where the pointer was last pressed or moved to.
  Offset? _pointer;
  late DateTime _now;

  /// The smallest a window is made by its grips.
  static const minimum = Size(200, 120);

  DesktopState get state {
    final ratio = _ratio();
    final clients = _source.clients.value;
    // Where each surface's own top-left is, which a subsurface is placed
    // from, and which window or popup each belongs to.
    final origins = <int, Offset>{};
    final owners = <int, int>{};
    final windows = <DesktopWindow>[];
    for (final placed in _desk.windows) {
      // A window with nothing drawn is not shown: not yet, or no longer.
      if (placed.client.buffer.isEmpty) continue;
      final window = _drawn(placed, ratio);
      windows.add(window);
      if (!window.minimized) {
        origins[window.id] = window.content.topLeft - window.crop.topLeft;
        owners[window.id] = window.id;
      }
    }
    final popups = _popups(windows, clients.popups, ratio, origins, owners);
    final parts = <int, List<DesktopSurface>>{};
    for (final sub in clients.subsurfaces) {
      final origin = origins[sub.parent];
      if (origin == null || sub.buffer.isEmpty) continue;
      final rect = (origin + sub.offset / ratio) & sub.buffer / ratio;
      origins[sub.id] = rect.topLeft;
      final owner = owners[sub.id] = owners[sub.parent]!;
      (parts[owner] ??= []).add(
        DesktopSurface(id: sub.id, rect: rect, buffer: rect.size, crop: Offset.zero & rect.size, live: sub.live),
      );
    }
    return DesktopState(
      windows: [
        for (final w in windows)
          if (parts[w.id] case final own?) w.withParts(own) else w,
      ],
      popups: [
        for (final p in popups) ...[p, ...?parts[p.id]],
      ],
      now: _now,
    );
  }

  DesktopWindow _drawn(Placed placed, double ratio) {
    final client = placed.client;
    return DesktopWindow(
      id: client.id,
      title: client.title.isEmpty ? client.appId : client.title,
      appId: client.appId,
      frame: placed.position & _frameSize(client, ratio),
      decorated: client.serverDecorated,
      focused: client.id == _desk.focused,
      maximized: placed.maximized,
      tiled: placed.tiled,
      minimized: placed.minimized,
      live: client.live,
      buffer: client.buffer / ratio,
      crop: _scale(client.crop, 1 / ratio),
    );
  }

  /// Each popup against where its parent's window was drawn, parents
  /// first; each one's own top-left kept in [origins] for its parts.
  List<DesktopSurface> _popups(
    List<DesktopWindow> windows,
    List<Popup> all,
    double ratio,
    Map<int, Offset> origins,
    Map<int, int> owners,
  ) {
    final placedAt = {
      for (final w in windows)
        if (!w.minimized) w.id: w.content.topLeft,
    };
    final popups = <DesktopSurface>[];
    for (final popup in all) {
      final origin = placedAt[popup.parent];
      if (origin == null || popup.crop.isEmpty) continue;
      final rect = (origin + popup.offset / ratio) & popup.crop.size / ratio;
      final crop = _scale(popup.crop, 1 / ratio);
      placedAt[popup.id] = rect.topLeft;
      origins[popup.id] = rect.topLeft - crop.topLeft;
      owners[popup.id] = popup.id;
      popups.add(DesktopSurface(id: popup.id, rect: rect, buffer: popup.buffer / ratio, crop: crop, live: popup.live));
    }
    return popups;
  }

  static Rect _scale(Rect rect, double by) =>
      Rect.fromLTWH(rect.left * by, rect.top * by, rect.width * by, rect.height * by);

  /// The whole window for what the program drew: its window, and the title
  /// bar if the desktop draws one.
  static Size _frameSize(Client client, double ratio) {
    final content = client.crop.size / ratio;
    return client.serverDecorated ? Size(content.width, content.height + DesktopWindow.titleHeight) : content;
  }

  /// The program's size, in its own pixels, for a window of [frame].
  Size _contentSize(Client client, Size frame) {
    final content = client.serverDecorated ? Size(frame.width, frame.height - DesktopWindow.titleHeight) : frame;
    return content * _ratio();
  }

  void _onClients() {
    var desk = _desk.withClients(_source.clients.value.windows);
    // A window resized by its left or top edge keeps its other edge where
    // it was, whatever size its program drew at.
    if (_grab case _Grab(:final id, edge: final edge?, :final from) when desk[id] != null) {
      final size = _frameSize(desk[id]!.client, _ratio());
      final left = edge.west ? from.right - size.width : desk[id]!.position.dx;
      final top = edge.north ? from.bottom - size.height : desk[id]!.position.dy;
      desk = desk.moveTo(id, Offset(left, top));
    }
    // Every report is drawn: a popup or a part of a window coming or going
    // changes no window on the desk.
    _desk = desk;
    notifyListeners();
  }

  void _set(Desk desk) {
    if (desk == _desk) return;
    _desk = desk;
    notifyListeners();
  }

  void _tick() {
    final now = _clock();
    if (now.minute == _now.minute && now.hour == _now.hour) return;
    _now = now;
    notifyListeners();
  }

  void onFocus(int id) => _set(_desk.focus(id));

  void onClose(int id) => _source.close(id);

  void onMinimize(int id) => _set(_desk.minimize(id));

  /// A window in the panel: the one in use is put away, any other brought
  /// up.
  void onPanelPressed(int id) {
    final window = _desk[id];
    if (window == null) return;
    _set(window.client.id == _desk.focused && !window.minimized ? _desk.minimize(id) : _desk.focus(id));
  }

  /// The window filling the desk, or, filling it already, back where it
  /// was.
  void onMaximize(int id) {
    final window = _desk[id];
    if (window == null) return;
    window.maximized ? _untile(id) : _tile(id, Tile.full);
  }

  /// Holds [id] as [tile], asking its program for the size that is.
  void _tile(int id, Tile tile) {
    final window = _desk[id];
    if (window == null) return;
    final client = window.client;
    final half = Size(_deskSize.width / 2, _deskSize.height);
    final (at, size) = switch (tile) {
      Tile.left => (Offset.zero, half),
      Tile.right => (Offset(half.width, 0), half),
      _ => (Offset.zero, _deskSize),
    };
    final from = window.position & _frameSize(client, _ratio());
    _set(_desk.tileAs(id, tile, from: from, at: at).focus(id));
    if (tile == Tile.full) {
      _source.maximize(id, maximized: true, size: _contentSize(client, size));
    } else {
      // A program that was filling the desk is told it no longer does.
      if (window.maximized) _source.maximize(id, maximized: false, size: _contentSize(client, size));
      _source.resize(id, _contentSize(client, size));
    }
  }

  /// [id] free again, where and at the size it was before it was tiled.
  void _untile(int id) {
    final window = _desk[id];
    final restore = window?.restore;
    if (window == null || restore == null) return;
    _set(_desk.restore(id));
    final size = _contentSize(window.client, restore.size);
    if (window.maximized) {
      _source.maximize(id, maximized: false, size: size);
    } else {
      _source.resize(id, size);
    }
  }

  /// Super and an arrow, on the window in use: up fills the desk; left and
  /// right hold it to that half, or free it if it is held there; down frees
  /// a held window and puts a free one away.
  void onSnap(AxisDirection direction) {
    final id = _desk.focused;
    final window = id == null ? null : _desk[id];
    if (id == null || window == null) return;
    switch (direction) {
      case AxisDirection.up:
        if (!window.maximized) _tile(id, Tile.full);
      case AxisDirection.down:
        window.tiled ? _untile(id) : onMinimize(id);
      case AxisDirection.left:
        window.tile == Tile.left ? _untile(id) : _tile(id, Tile.left);
      case AxisDirection.right:
        window.tile == Tile.right ? _untile(id) : _tile(id, Tile.right);
    }
  }

  /// The windows as they were stacked when Alt+Tab began, top first, and
  /// how far through them it has come.
  List<int>? _cycle;
  int _cycled = 0;

  /// Alt+Tab: the next window down the stack as it was when Alt+Tab began,
  /// in use, each Tab one further; so one Tab goes back to the window used
  /// before.
  void onCycle() {
    final cycle = _cycle ??= [for (final w in _desk.windows.reversed) w.client.id];
    if (cycle.length < 2) return;
    _cycled = (_cycled + 1) % cycle.length;
    onFocus(cycle[_cycled]);
  }

  /// Alt let go: the next Alt+Tab starts again from the top.
  void onCycleDone() {
    _cycle = null;
    _cycled = 0;
  }

  void onDeskSize(Size size) => _deskSize = size;

  void onContent(List<(int, Rect)> content) => _source.showContent(content, focused: _desk.focused);

  /// A move begun on the window's title bar, or asked for by its program,
  /// from where the pointer was pressed.
  void onMoveStart(int id) => _hold(id, null);

  void onResizeStart(int id, WindowEdge edge) => _hold(id, edge);

  void _hold(int id, WindowEdge? edge) {
    final window = _desk[id];
    if (window == null || window.tiled) return;
    _set(_desk.focus(id));
    _grab = _Grab(id: id, edge: edge, from: window.position & _frameSize(window.client, _ratio()));
  }

  /// A press: a title bar or a grip has the press before the desktop does,
  /// so a hold it began takes the press as where it took hold.
  void onPointerDown(Offset position) {
    _pointer = position;
    _grab?.pointer ??= position;
  }

  void onPointerMove(Offset position) {
    final last = _pointer;
    _pointer = position;
    final grab = _grab;
    if (grab == null) return;
    // A program asks to be moved after its press: where the pointer last
    // was is where it took hold.
    final start = grab.pointer ??= last ?? position;
    final travel = position - start;
    final window = _desk[grab.id];
    if (window == null) {
      _grab = null;
      return;
    }
    final edge = grab.edge;
    if (edge == null) {
      // The top stays on the desk: a title bar above it is out of reach.
      _set(_desk.moveTo(grab.id, Offset(grab.from.left + travel.dx, max(0, grab.from.top + travel.dy))));
      return;
    }
    final from = grab.from;
    final width = max(
      minimum.width,
      from.width +
          (edge.east
              ? travel.dx
              : edge.west
              ? -travel.dx
              : 0),
    );
    final height = max(
      minimum.height,
      from.height +
          (edge.south
              ? travel.dy
              : edge.north
              ? -travel.dy
              : 0),
    );
    _source.resize(grab.id, _contentSize(window.client, Size(width, height)));
  }

  void onPointerUp() => _grab = null;

  @override
  void dispose() {
    _ticker.cancel();
    _moves.cancel();
    _resizes.cancel();
    _source.clients.removeListener(_onClients);
    super.dispose();
  }
}

/// A window held by the pointer, to move it or, by [edge], to resize it.
class _Grab {
  _Grab({required this.id, required this.edge, required this.from});

  final int id;
  final WindowEdge? edge;

  /// The window when it was taken hold of.
  final Rect from;

  /// Where the pointer took hold: the press, or where it last was when a
  /// program asked to be moved.
  Offset? pointer;
}

extension on WindowEdge {
  bool get west => this == WindowEdge.west || this == WindowEdge.northWest || this == WindowEdge.southWest;
  bool get east => this == WindowEdge.east || this == WindowEdge.northEast || this == WindowEdge.southEast;
  bool get north => this == WindowEdge.north || this == WindowEdge.northWest || this == WindowEdge.northEast;
  bool get south => this == WindowEdge.south || this == WindowEdge.southWest || this == WindowEdge.southEast;
}
