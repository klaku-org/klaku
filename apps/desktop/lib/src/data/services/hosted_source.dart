import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';
import 'window_source.dart';

/// An app the desktop can open in a window it hosts.
@immutable
class HostedApp {
  const HostedApp({required this.appId, required this.title, required this.size, required this.build});

  /// The app [spec] describes, hosted on [host]'s platform made its own
  /// ([KlakuPlatform.forApp]), at [density]. Its environment is made once,
  /// and shared by each window it opens in.
  static Future<HostedApp> fromSpec<E>(KlakuAppSpec<E> spec, KlakuPlatform host, {KDensity? density}) async {
    final environment = await spec.environment(host.forApp(spec.id, uses: spec.uses));
    return HostedApp(
      appId: spec.appId,
      title: spec.title,
      size: spec.size ?? const Size(640, 480),
      build: (window) => spec.app(
        host.forApp(spec.id, window: window, uses: spec.uses),
        environment,
        density: density,
      ),
    );
  }

  final String appId;

  /// The window's title, until the app has a way to change it.
  final String title;

  /// The size a new window opens at, in logical pixels.
  final Size size;

  /// Builds the app filling the window it is given, which it moves, resizes
  /// and closes from the frame it draws itself. Called once for each window
  /// opened.
  final Widget Function(AppWindow window) build;
}

/// Windows whose content is a Klaku app's widget, drawn by the shell in its own
/// tree: the desktop in a web page, where there is no compositor and no other
/// program. Each app draws its own frame, as Klaku's apps do in the
/// compositor, and asks this source to move, resize or close its window.
///
/// Sizes reported on [clients] are in physical pixels, like the compositor's,
/// so the desktop treats both alike.
class HostedSource implements WindowSource {
  HostedSource({double Function()? ratio})
    : _ratio = ratio ?? (() => PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1);

  final double Function() _ratio;
  final _clients = ValueNotifier(const Clients());
  final _moves = StreamController<int>.broadcast();
  final _resizes = StreamController<(int, WindowEdge)>.broadcast();

  /// Each open window's content, built once when it opened and kept for as
  /// long as the window is open, so the app keeps its state while the window
  /// moves, is minimized, or goes down the stack.
  final _content = <int, Widget>{};
  int _next = 1;

  @override
  ValueListenable<Clients> get clients => _clients;

  @override
  Stream<int> get moveRequests => _moves.stream;

  @override
  Stream<(int, WindowEdge)> get resizeRequests => _resizes.stream;

  /// Opens [app] in a new window, on top, and returns its id.
  int open(HostedApp app) {
    final id = _next++;
    _content[id] = app.build(_HostedWindow(this, id));
    _change(
      (windows) => [
        ...windows,
        Client(id: id, title: app.title, appId: app.appId, buffer: app.size * _ratio(), live: false),
      ],
    );
    return id;
  }

  /// The app in window [id], seeing its window as its screen, or null if [id]
  /// is not a window of this source.
  Widget? content(int id) {
    final app = _content[id];
    if (app == null) return null;
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery(
        data: MediaQuery.of(context).copyWith(size: constraints.biggest),
        child: app,
      ),
    );
  }

  @override
  void close(int id) {
    _content.remove(id);
    _change((windows) => windows.where((w) => w.id != id).toList());
  }

  /// The app draws at whatever size its window is given, so a request is
  /// granted at once.
  @override
  void resize(int id, Size size) {
    _change(
      (windows) => [
        for (final w in windows)
          w.id == id ? Client(id: w.id, title: w.title, appId: w.appId, buffer: size, live: false) : w,
      ],
    );
  }

  @override
  void maximize(int id, {required bool maximized, required Size size}) => resize(id, size);

  /// The shell's own tree routes input to its content, so there is no one to
  /// tell where it was drawn or which window has focus.
  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) {}

  /// Applies [change] to the windows. Made while a frame is being built, as
  /// when an app opens a window as it starts, it waits for the frame to end,
  /// since the desktop is being built from what it changes.
  void _change(List<Client> Function(List<Client>) change) =>
      _later(() => _clients.value = Clients(windows: change(_clients.value.windows)));

  /// Runs [action] now, or after the frame being built.
  static void _later(VoidCallback action) {
    if (SchedulerBinding.instance.schedulerPhase case SchedulerPhase.idle || SchedulerPhase.postFrameCallbacks) {
      action();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) => action());
    }
  }

  @override
  void dispose() {
    _moves.close();
    _resizes.close();
    _clients.dispose();
  }
}

/// A hosted window as its app sees it: frameless, so the app draws the frame
/// and hands moves, resizes and closing to the desktop.
class _HostedWindow implements AppWindow {
  _HostedWindow(this._source, this._id);

  final HostedSource _source;
  final int _id;

  @override
  bool get frameless => true;

  @override
  bool makeSeeThrough() => false;

  @override
  void beginMove() => _source._moves.add(_id);

  @override
  void beginResize(WindowEdge edge) => _source._resizes.add((_id, edge));

  @override
  void close() => _source.close(_id);
}
