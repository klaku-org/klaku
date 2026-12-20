import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';
import '../../rust/api.dart' as compositor;
import '../../rust/frb_generated.dart';
import 'window_source.dart';

/// The windows served by the compositor (`compositor/`), through the API it
/// exports to the shell in their shared process (`compositor/src/api.rs`,
/// bridged into `lib/src/rust/`). Only window lists and rectangles cross,
/// never pixels; those reach the shell as textures.
class CompositorSource implements WindowSource {
  /// Over the compositor's API once [CompositorApi] is initialized, or
  /// mocked in a test ([CompositorApi.initMock]).
  @visibleForTesting
  CompositorSource.overApi() {
    _subscriptions = [
      compositor.windows().listen((windows) => _clients.value = toClients(windows)),
      compositor.moveRequests().listen(_moves.add),
      compositor.resizeRequests().listen((resize) => _resizes.add((resize.textureId, toWindowEdge(resize.edge)))),
    ];
  }

  /// Connects to the compositor this shell runs in. The API is looked up in
  /// the process itself, which exports it.
  static Future<CompositorSource> connect() async {
    await CompositorApi.init(externalLibrary: ExternalLibrary.process(iKnowHowToUseIt: true));
    return CompositorSource.overApi();
  }

  late final List<StreamSubscription<Object?>> _subscriptions;
  final _clients = ValueNotifier(const Clients());
  final _moves = StreamController<int>.broadcast();
  final _resizes = StreamController<(int, WindowEdge)>.broadcast();
  List<compositor.ContentRect>? _lastContent;
  int? _lastFocused;

  /// Device pixel ratio. The compositor works in physical (output) pixels, the
  /// shell in logical pixels.
  double get _ratio => PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1;

  @override
  ValueListenable<Clients> get clients => _clients;

  @override
  Stream<int> get moveRequests => _moves.stream;

  @override
  Stream<(int, WindowEdge)> get resizeRequests => _resizes.stream;

  @override
  void close(int id) => compositor.close(textureId: id);

  @override
  void resize(int id, Size size) =>
      compositor.resize(textureId: id, width: size.width.round(), height: size.height.round());

  @override
  void maximize(int id, {required bool maximized, required Size size}) =>
      compositor.maximize(textureId: id, maximized: maximized, width: size.width.round(), height: size.height.round());

  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) {
    final ratio = _ratio;
    final windows = [
      for (final (id, rect) in content)
        compositor.ContentRect(
          textureId: id,
          x: rect.left * ratio,
          y: rect.top * ratio,
          width: rect.width * ratio,
          height: rect.height * ratio,
        ),
    ];
    // The shell shows its content after every frame it lays out, and most
    // are the same as the last.
    if (focused == _lastFocused && listEquals(windows, _lastContent)) return;
    _lastContent = windows;
    _lastFocused = focused;
    compositor.showContent(windows: windows, focused: focused);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _moves.close();
    _resizes.close();
    _clients.dispose();
  }
}

/// The compositor's report of its windows, popups and subsurfaces, as the
/// shell's [Clients].
@visibleForTesting
Clients toClients(compositor.Windows windows) {
  Rect crop(compositor.Crop crop) =>
      Rect.fromLTWH(crop.x.toDouble(), crop.y.toDouble(), crop.width.toDouble(), crop.height.toDouble());
  Size size(int width, int height) => Size(width.toDouble(), height.toDouble());
  Offset offset(int x, int y) => Offset(x.toDouble(), y.toDouble());

  return Clients(
    windows: [
      for (final window in windows.windows)
        Client(
          id: window.textureId,
          title: window.title,
          appId: window.appId,
          buffer: size(window.width, window.height),
          crop: crop(window.crop),
          serverDecorated: window.serverDecorated,
        ),
    ],
    popups: [
      for (final popup in windows.popups)
        Popup(
          id: popup.textureId,
          parent: popup.parentTextureId,
          offset: offset(popup.x, popup.y),
          buffer: size(popup.width, popup.height),
          crop: crop(popup.crop),
        ),
    ],
    subsurfaces: [
      for (final part in windows.subsurfaces)
        Subsurface(
          id: part.textureId,
          parent: part.parentTextureId,
          offset: offset(part.x, part.y),
          buffer: size(part.width, part.height),
        ),
    ],
  );
}

/// The compositor's name for an edge, as the shell's.
@visibleForTesting
WindowEdge toWindowEdge(compositor.Edge edge) => switch (edge) {
  compositor.Edge.northWest => WindowEdge.northWest,
  compositor.Edge.north => WindowEdge.north,
  compositor.Edge.northEast => WindowEdge.northEast,
  compositor.Edge.west => WindowEdge.west,
  compositor.Edge.east => WindowEdge.east,
  compositor.Edge.southWest => WindowEdge.southWest,
  compositor.Edge.south => WindowEdge.south,
  compositor.Edge.southEast => WindowEdge.southEast,
};
