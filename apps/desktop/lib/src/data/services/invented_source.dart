import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';
import 'window_source.dart';

/// Fake windows for running the shell standalone (`flutter run -d linux` in
/// apps/desktop): no compositor and no programs. Every request is granted
/// immediately, as if a program redrew at exactly the requested size.
class InventedSource implements WindowSource {
  InventedSource([List<Client>? windows]) : _clients = ValueNotifier(Clients(windows: windows ?? invented));

  /// A calculator, a folder and a terminal; the terminal draws its own frame.
  static final invented = [
    Client(
      id: 1,
      title: 'Calculator',
      appId: 'org.klaku.Calculator',
      buffer: Size(340, 520),
      serverDecorated: true,
      live: false,
    ),
    Client(
      id: 2,
      title: 'Documents',
      appId: 'org.klaku.Files',
      buffer: Size(960, 640),
      serverDecorated: true,
      live: false,
    ),
    Client(id: 3, title: 'Terminal', appId: 'foot', buffer: Size(860, 540), live: false),
  ];

  final ValueNotifier<Clients> _clients;

  @override
  ValueListenable<Clients> get clients => _clients;

  @override
  Stream<int> get moveRequests => const Stream.empty();

  @override
  Stream<(int, WindowEdge)> get resizeRequests => const Stream.empty();

  @override
  void close(int id) => _change((windows) => windows.where((w) => w.id != id).toList());

  @override
  void resize(int id, Size size) => _change(
    (windows) => [
      for (final w in windows)
        w.id == id
            ? Client(
                id: w.id,
                title: w.title,
                appId: w.appId,
                buffer: size,
                serverDecorated: w.serverDecorated,
                live: false,
              )
            : w,
    ],
  );

  @override
  void maximize(int id, {required bool maximized, required Size size}) => resize(id, size);

  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) {}

  void _change(List<Client> Function(List<Client>) change) =>
      _clients.value = Clients(windows: change(_clients.value.windows));

  @override
  void dispose() => _clients.dispose();
}
