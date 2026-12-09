import 'dart:math';

import 'package:flutter/widgets.dart';

import '../data/services/window_platform.dart';
import 'package:klaku_window/klaku_window.dart';
import 'desk.dart';

export '../data/services/window_platform.dart';

/// Windows drawn on a desk in the page, for the web demo: the window manager
/// is this, and [Desk] draws what it says.
///
/// It keeps the windows in stacking order, the top one active, and moves or
/// resizes a window when its content hands it over, as a desktop's window
/// manager does, following the pointer until it is let go.
class DeskPlatform extends ChangeNotifier implements WindowPlatform {
  /// A desk of [size], until it is laid out and knows its own.
  DeskPlatform({this._size = const Size(1024, 720)});

  /// Bottom to top.
  final List<DeskWindow> _windows = [];
  DeskWindow? _active;
  Size _size;
  int _cascade = 0;
  _Gesture? _gesture;

  /// The smallest a window can be made.
  static const minSize = Size(200, 140);

  /// How much of a window is kept on the desk, so it can always be got back.
  static const _keep = 80.0;

  /// The windows, bottom to top.
  List<DeskWindow> get windows => List.unmodifiable(_windows);

  DeskWindow? get active => _active;

  @override
  bool get frameless => true;

  @override
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  }) {
    final window = DeskWindow._(this, title, _placeFor(role, size) & size, onCloseRequested);
    _windows.add(window);
    activate(window);
    return window;
  }

  @override
  Widget present(List<PresentedWindow> windows) => Desk(platform: this, windows: windows);

  /// The main window at the right, out of the work's way; utilities in the
  /// middle; documents stepping down from the top left, as a window manager
  /// places what has no place of its own.
  Offset _placeFor(WindowRole role, Size size) {
    if (role == WindowRole.main) return Offset(max(0, _size.width - size.width - 48), 48);
    if (role == WindowRole.utility) {
      return Offset(max(0, (_size.width - size.width) / 2), max(0, (_size.height - size.height) / 3));
    }
    final step = 32.0 * (_cascade++ % 8);
    return Offset(48 + step, 48 + step);
  }

  /// Raises [window] and makes it the one being worked in.
  void activate(DeskWindow window) {
    if (_active == window && _windows.last == window) return;
    _windows
      ..remove(window)
      ..add(window);
    final was = _active;
    _active = window;
    was?._changed();
    window._changed();
    notifyListeners();
  }

  /// The desk is [size] now; windows are kept on it from their next move.
  void resize(Size size) => _size = size;

  void _destroy(DeskWindow window) {
    if (!_windows.remove(window)) return;
    if (_active == window) {
      _active = _windows.lastOrNull;
      _active?._changed();
    }
    if (_gesture?.window == window) _gesture = null;
    notifyListeners();
  }

  void _begin(DeskWindow window, WindowEdge? edge) => _gesture = _Gesture(window, edge);

  /// Where the pointer went down, for the move or resize just begun.
  void pointerDown(Offset position) {
    final gesture = _gesture;
    if (gesture != null && gesture.anchor == null) {
      gesture
        ..anchor = position
        ..start = gesture.window.rect;
    }
  }

  void pointerMoved(Offset position) {
    final gesture = _gesture;
    final anchor = gesture?.anchor;
    if (gesture == null || anchor == null) return;
    final d = position - anchor;
    final start = gesture.start!;
    final rect = switch (gesture.edge) {
      null => start.shift(d),
      final edge => _resized(start, edge, d),
    };
    gesture.window._setRect(_kept(rect));
  }

  void pointerUp() => _gesture = null;

  static Rect _resized(Rect r, WindowEdge edge, Offset d) {
    var (left, top, right, bottom) = (r.left, r.top, r.right, r.bottom);
    if (edge case WindowEdge.west || WindowEdge.northWest || WindowEdge.southWest) {
      left = min(left + d.dx, right - minSize.width);
    }
    if (edge case WindowEdge.east || WindowEdge.northEast || WindowEdge.southEast) {
      right = max(right + d.dx, left + minSize.width);
    }
    if (edge case WindowEdge.north || WindowEdge.northWest || WindowEdge.northEast) {
      top = min(top + d.dy, bottom - minSize.height);
    }
    if (edge case WindowEdge.south || WindowEdge.southWest || WindowEdge.southEast) {
      bottom = max(bottom + d.dy, top + minSize.height);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  /// [rect], moved as little as keeps its top edge on the desk and a piece of
  /// it to grab.
  Rect _kept(Rect rect) {
    final dx = rect.left.clamp(_keep - rect.width, max(0.0, _size.width - _keep)) - rect.left;
    final dy = rect.top.clamp(0.0, max(0.0, _size.height - _keep)) - rect.top;
    return rect.shift(Offset(dx, dy));
  }
}

/// A move or resize under way: the window, the edge it is resized from (none
/// for a move), and where the pointer and the window were when it began.
class _Gesture {
  _Gesture(this.window, this.edge);

  final DeskWindow window;
  final WindowEdge? edge;
  Offset? anchor;
  Rect? start;
}

/// One window on a [DeskPlatform]'s desk.
class DeskWindow extends ChangeNotifier implements PlatformWindow {
  DeskWindow._(this._desk, this.title, this._rect, this.onCloseRequested);

  final DeskPlatform _desk;
  String title;
  Rect _rect;

  /// The desk's own close, which a desk window has no way to ask for: kept for
  /// a desk that grows one.
  final VoidCallback onCloseRequested;

  Rect get rect => _rect;

  @override
  Size get contentSize => _rect.size;

  @override
  Offset get position => _rect.topLeft;

  @override
  bool get isActive => _desk.active == this;

  @override
  void setTitle(String title) => this.title = title;

  @override
  void activate() => _desk.activate(this);

  @override
  void moveTo(Offset position) => _setRect(_desk._kept(position & _rect.size));

  @override
  void beginMove() => _desk._begin(this, null);

  @override
  void beginResize(WindowEdge edge) => _desk._begin(this, edge);

  @override
  void destroy() => _desk._destroy(this);

  void _setRect(Rect rect) {
    if (rect == _rect) return;
    _rect = rect;
    _changed();
  }

  void _changed() => notifyListeners();
}
