import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/desk/desk_platform.dart';
import 'package:klaku_notes/src/domain/note_edge.dart';

void main() {
  late DeskPlatform desk;

  setUp(() => desk = DeskPlatform(size: const Size(1000, 700)));

  DeskWindow open(WindowRole role, {Size size = const Size(300, 300)}) =>
      desk.createWindow(role: role, size: size, title: 'w', onCloseRequested: () {}) as DeskWindow;

  test('a new window is on top and active; activating another raises it', () {
    final a = open(WindowRole.document);
    final b = open(WindowRole.document);
    expect(desk.windows, [a, b]);
    expect(b.isActive, isTrue);

    a.activate();
    expect(desk.windows, [b, a]);
    expect([a.isActive, b.isActive], [true, false]);

    a.destroy();
    expect(desk.windows, [b]);
    expect(b.isActive, isTrue);
  });

  test('the list opens at the right, notes step down from the top left', () {
    final list = open(WindowRole.main, size: const Size(360, 520));
    expect(list.position, const Offset(1000 - 360 - 48, 48));
    final first = open(WindowRole.document), second = open(WindowRole.document);
    expect(second.position - first.position, const Offset(32, 32));
  });

  test('a window handed over follows the pointer until it is let go', () {
    final w = open(WindowRole.document)..moveTo(const Offset(100, 100));
    w.beginMove();
    desk
      ..pointerDown(const Offset(150, 110))
      ..pointerMoved(const Offset(250, 160))
      ..pointerUp()
      ..pointerMoved(const Offset(600, 600));
    expect(w.position, const Offset(200, 150));
  });

  test('resizing keeps a window its smallest size', () {
    final w = open(WindowRole.document)..moveTo(const Offset(100, 100));
    w.beginResize(NoteEdge.southEast);
    desk
      ..pointerDown(const Offset(400, 400))
      ..pointerMoved(const Offset(0, 0));
    expect(w.contentSize, DeskPlatform.minSize);
    expect(w.position, const Offset(100, 100));
  });

  test('a window cannot be lost off the desk', () {
    final w = open(WindowRole.document)..moveTo(const Offset(5000, -300));
    expect(w.position.dy, 0);
    expect(w.position.dx, lessThan(1000));
  });
}
