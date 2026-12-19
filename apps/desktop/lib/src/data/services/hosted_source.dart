import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';
import 'window_source.dart';

/// An app the desktop can open in a window it hosts.
@immutable
class HostedApp {
  const HostedApp({required this.appId, required this.title, required this.size, required this.build});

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

  /// The roots of the apps that open their own windows ([run]), built out of
  /// sight by [host].
  final _roots = ValueNotifier(const <Widget>[]);

  /// The windows those apps opened, and what each shows, as they last
  /// presented them.
  final _platformWindows = <int, _PlatformWindow>{};
  final _shown = ValueNotifier(const <int, Widget>{});

  /// The window with keyboard focus, as the desktop last reported it.
  int? _focused;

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

  /// The windows of app [appId], one that opens its own through a
  /// [WindowPlatform], as Klaku Notes opens one a note: each is one of the
  /// desktop's, showing what the app presents in it.
  WindowPlatform platform(String appId) => _HostedPlatform(this, appId);

  /// Runs [root], the root of an app that opens its windows through a
  /// [platform] of this source. It is built out of sight by [host].
  void run(Widget root) => _roots.value = [..._roots.value, root];

  /// [desktop], with the roots of the apps [run] runs built behind it, where
  /// nothing of them shows.
  Widget host(Widget desktop) => Stack(
    children: [
      Positioned.fill(child: desktop),
      ValueListenableBuilder(
        valueListenable: _roots,
        builder: (context, roots, _) => Offstage(child: Stack(children: roots)),
      ),
    ],
  );

  /// The app in window [id], seeing its window as its screen, or null if [id]
  /// is not a window of this source.
  Widget? content(int id) {
    final Widget app;
    if (_content[id] case final built?) {
      app = built;
    } else if (_platformWindows.containsKey(id)) {
      app = ValueListenableBuilder(
        valueListenable: _shown,
        builder: (context, shown, _) => shown[id] ?? const SizedBox.shrink(),
      );
    } else {
      return null;
    }
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery(
        data: MediaQuery.of(context).copyWith(size: constraints.biggest),
        child: app,
      ),
    );
  }

  /// Closes window [id]: at once for an app given its window ([open]); for one
  /// that opens its own ([run]), by asking it, which closes the window itself,
  /// or not, as a note left empty or a list that must stay may decide.
  @override
  void close(int id) {
    if (_platformWindows[id] case final window?) return window.onCloseRequested();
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
    // An app that keeps its windows' sizes hears of it.
    if (_platformWindows[id] case final window?) _later(window._changed);
  }

  @override
  void maximize(int id, {required bool maximized, required Size size}) => resize(id, size);

  /// The shell's own tree routes input to its content, so there is no one to
  /// tell where it was drawn; which window has focus is told to the windows
  /// of apps that ask ([PlatformWindow.isActive]).
  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) {
    if (focused == _focused) return;
    final was = _platformWindows[_focused];
    _focused = focused;
    _later(() {
      was?._changed();
      _platformWindows[focused]?._changed();
    });
  }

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

  Client? _client(int id) => _clients.value.windows.where((w) => w.id == id).firstOrNull;

  @override
  void dispose() {
    _moves.close();
    _resizes.close();
    _clients.dispose();
    _roots.dispose();
    _shown.dispose();
  }
}

/// The windows of an app [HostedSource.run] runs, each one of the desktop's.
class _HostedPlatform implements WindowPlatform {
  _HostedPlatform(this._source, this._appId);

  final HostedSource _source;
  final String _appId;

  /// The app draws each window's frame, as Klaku's apps do in the compositor.
  @override
  bool get frameless => true;

  /// The desk places the window, as it places any: [role] is not used yet.
  @override
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  }) {
    final source = _source;
    final id = source._next++;
    final window = source._platformWindows[id] = _PlatformWindow(source, id, onCloseRequested);
    source._change(
      (windows) => [
        ...windows,
        Client(id: id, title: title, appId: _appId, buffer: size * source._ratio(), live: false),
      ],
    );
    return window;
  }

  /// Draws nothing where it is built: each window's content is drawn in that
  /// window, once this frame is built.
  @override
  Widget present(List<PresentedWindow> windows) => _Presenter(_source, windows);
}

/// Hands what an app presents to the windows it is presented in.
class _Presenter extends StatefulWidget {
  const _Presenter(this.source, this.windows);

  final HostedSource source;
  final List<PresentedWindow> windows;

  @override
  State<_Presenter> createState() => _PresenterState();
}

class _PresenterState extends State<_Presenter> {
  @override
  void initState() {
    super.initState();
    _hand();
  }

  @override
  void didUpdateWidget(_Presenter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hand();
  }

  void _hand() {
    final source = widget.source;
    final shown = {
      for (final (:key, :window, :child) in widget.windows)
        if (window case _PlatformWindow(:final id)) id: KeyedSubtree(key: key, child: child),
    };
    HostedSource._later(() => source._shown.value = shown);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// One window of an app [HostedSource.run] runs, as the app sees it.
class _PlatformWindow extends ChangeNotifier implements PlatformWindow {
  _PlatformWindow(this._source, this.id, this.onCloseRequested);

  final HostedSource _source;
  final int id;

  /// The app's answer to the window being closed from the desktop.
  final VoidCallback onCloseRequested;

  @override
  Size get contentSize => switch (_source._client(id)) {
    final client? => client.buffer / _source._ratio(),
    null => Size.zero,
  };

  /// Where a window is, is the desk's to know.
  @override
  Offset? get position => null;

  @override
  bool get isActive => _source._focused == id;

  @override
  void setTitle(String title) => _source._change(
    (windows) => [
      for (final w in windows)
        w.id == id ? Client(id: w.id, title: title, appId: w.appId, buffer: w.buffer, live: false) : w,
    ],
  );

  /// The desktop raises a window when it is pressed; an app can't raise one
  /// itself yet.
  @override
  void activate() {}

  /// Where a window is, is the desk's to decide.
  @override
  void moveTo(Offset position) {}

  @override
  void beginMove() => _source._moves.add(id);

  @override
  void beginResize(WindowEdge edge) => _source._resizes.add((id, edge));

  @override
  void destroy() {
    final source = _source;
    if (source._platformWindows.remove(id) == null) return;
    source._change((windows) => windows.where((w) => w.id != id).toList());
    HostedSource._later(() => source._shown.value = {...source._shown.value}..remove(id));
  }

  void _changed() => notifyListeners();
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
