import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';
import 'window_source.dart';

/// The windows served by the compositor (`compositor/`), over its platform
/// channels, as JSON in both directions in the format
/// `compositor/src/channels.rs` reads and writes. Only window lists and
/// rectangles go over the channels, never pixels; those reach the shell as
/// textures.
class CompositorSource implements WindowSource {
  CompositorSource() {
    _windows.setMessageHandler((message) async {
      if (message is Map) _clients.value = parseClients(message);
      return null;
    });
    _gestures.setMessageHandler((message) async {
      switch (message) {
        case {'type': 'move', 'textureId': final num id}:
          _moves.add(id.toInt());
        case {'type': 'resize', 'textureId': final num id, 'edge': final String edge}:
          if (WindowEdge.values.asNameMap()[edge] case final edge?) _resizes.add((id.toInt(), edge));
      }
      return null;
    });
  }

  static const _windows = BasicMessageChannel<Object?>('klaku/windows', JSONMessageCodec());
  static const _layout = BasicMessageChannel<Object?>('klaku/layout', JSONMessageCodec());
  static const _requests = BasicMessageChannel<Object?>('klaku/requests', JSONMessageCodec());
  static const _gestures = BasicMessageChannel<Object?>('klaku/gestures', JSONMessageCodec());

  final _clients = ValueNotifier(const Clients());
  final _moves = StreamController<int>.broadcast();
  final _resizes = StreamController<(int, WindowEdge)>.broadcast();
  String? _lastLayout;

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
  void close(int id) => _requests.send({'type': 'close', 'textureId': id});

  @override
  void resize(int id, Size size) =>
      _requests.send({'type': 'resize', 'textureId': id, 'width': size.width.round(), 'height': size.height.round()});

  @override
  void maximize(int id, {required bool maximized, required Size size}) => _requests.send({
    'type': 'maximize',
    'textureId': id,
    'maximized': maximized,
    'width': size.width.round(),
    'height': size.height.round(),
  });

  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) {
    final ratio = _ratio;
    final message = {
      'windows': [
        for (final (id, rect) in content)
          {
            'textureId': id,
            'x': rect.left * ratio,
            'y': rect.top * ratio,
            'width': rect.width * ratio,
            'height': rect.height * ratio,
          },
      ],
      'focused': ?focused,
    };
    // The shell shows its content after every frame it lays out, and most
    // are the same as the last.
    final encoded = message.toString();
    if (encoded == _lastLayout) return;
    _lastLayout = encoded;
    _layout.send(message);
  }

  @override
  void dispose() {
    _windows.setMessageHandler(null);
    _gestures.setMessageHandler(null);
    _moves.close();
    _resizes.close();
    _clients.dispose();
  }
}

/// Parses the compositor's report of its windows, popups and subsurfaces.
@visibleForTesting
Clients parseClients(Map<Object?, Object?> message) {
  double number(Map<Object?, Object?> entry, String key, [double fallback = 0]) =>
      (entry[key] as num?)?.toDouble() ?? fallback;
  Rect crop(Map<Object?, Object?> entry, Size buffer) => Rect.fromLTWH(
    number(entry, 'cropX'),
    number(entry, 'cropY'),
    number(entry, 'cropWidth', buffer.width),
    number(entry, 'cropHeight', buffer.height),
  );

  return Clients(
    windows: [
      for (final entry in (message['windows'] as List? ?? const []).whereType<Map<Object?, Object?>>())
        if (entry['textureId'] case final num id)
          () {
            final buffer = Size(number(entry, 'width'), number(entry, 'height'));
            return Client(
              id: id.toInt(),
              title: entry['title'] as String? ?? '',
              appId: entry['appId'] as String? ?? '',
              buffer: buffer,
              crop: crop(entry, buffer),
              serverDecorated: entry['serverDecorated'] as bool? ?? false,
            );
          }(),
    ],
    popups: [
      for (final entry in (message['popups'] as List? ?? const []).whereType<Map<Object?, Object?>>())
        if ((entry['textureId'], entry['parentTextureId']) case (final num id, final num parent))
          () {
            final buffer = Size(number(entry, 'width'), number(entry, 'height'));
            return Popup(
              id: id.toInt(),
              parent: parent.toInt(),
              offset: Offset(number(entry, 'x'), number(entry, 'y')),
              buffer: buffer,
              crop: crop(entry, buffer),
            );
          }(),
    ],
    subsurfaces: [
      for (final entry in (message['subsurfaces'] as List? ?? const []).whereType<Map<Object?, Object?>>())
        if ((entry['textureId'], entry['parentTextureId']) case (final num id, final num parent))
          Subsurface(
            id: id.toInt(),
            parent: parent.toInt(),
            offset: Offset(number(entry, 'x'), number(entry, 'y')),
            buffer: Size(number(entry, 'width'), number(entry, 'height')),
          ),
    ],
  );
}
