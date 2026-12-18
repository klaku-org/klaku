import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_desktop/src/domain/client.dart';
import 'package:klaku_desktop/src/domain/desk.dart';

Client _client(int id, {String title = 'a window'}) => Client(id: id, title: title, buffer: const Size(400, 300));

void main() {
  test('a window opens on top, in use, a step from the last', () {
    final desk = const Desk().withClients([_client(1)]).withClients([_client(1), _client(2)]);
    expect([for (final w in desk.windows) w.client.id], [1, 2]);
    expect(desk.focused, 2);
    expect(desk[1]!.position, Desk.origin);
    expect(desk[2]!.position, Desk.origin + Desk.step);
  });

  test('a window keeps its place as its program draws again', () {
    var desk = const Desk().withClients([_client(1), _client(2)]).moveTo(1, const Offset(500, 40));
    desk = desk.withClients([_client(1, title: 'renamed'), _client(2)]);
    expect(desk[1]!.position, const Offset(500, 40));
    expect(desk[1]!.client.title, 'renamed');
  });

  test('a window gone leaves the one under it in use', () {
    final desk = const Desk().withClients([_client(1), _client(2)]).withClients([_client(1)]);
    expect(desk.windows, hasLength(1));
    expect(desk.focused, 1);
  });

  test('focusing raises, and brings a minimized window back', () {
    var desk = const Desk().withClients([_client(1), _client(2)]).minimize(1);
    expect(desk[1]!.minimized, isTrue);
    expect(desk.focused, 2);
    desk = desk.focus(1);
    expect([for (final w in desk.windows) w.client.id], [2, 1]);
    expect(desk[1]!.minimized, isFalse);
    expect(desk.focused, 1);
  });

  test('minimizing the last window leaves none in use', () {
    expect(const Desk().withClients([_client(1)]).minimize(1).focused, isNull);
  });

  test('a maximized window goes back where it was', () {
    var desk = const Desk().withClients([_client(1)]).moveTo(1, const Offset(300, 200));
    desk = desk.maximize(1, from: const Offset(300, 200) & const Size(400, 332), at: Offset.zero);
    expect(desk[1]!.maximized, isTrue);
    expect(desk[1]!.position, Offset.zero);
    desk = desk.restore(1);
    expect(desk[1]!.maximized, isFalse);
    expect(desk[1]!.position, const Offset(300, 200));
  });
}
