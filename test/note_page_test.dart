import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sticky_notes/src/note.dart';
import 'package:sticky_notes/src/note_host.dart';
import 'package:sticky_notes/src/note_page.dart';
import 'package:sticky_notes/src/palette.dart';

class _Book extends NoteBook {
  final note = Note(id: 'n', text: 'hello');
  @override
  Note? operator [](String id) => id == 'n' ? note : null;
  @override
  void setText(String id, String text) => note.text = text;
  @override
  void setColor(String id, NoteColor color) => note.color = color;
}

class _Host extends ChangeNotifier implements NoteHost {
  final moves = <String>[];
  @override
  bool get isActive => false;
  @override
  bool get canDrag => true;
  @override
  void beginMove(BuildContext context) => moves.add('move');
  @override
  void beginResize(BuildContext context, NoteEdge edge) => moves.add(edge.name);
  @override
  void setTitle(String title) {}
}

void main() {
  late _Host host;

  Future<void> pumpNote(WidgetTester tester) async {
    host = _Host();
    tester.view.physicalSize = const Size(280, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: NotePage(store: _Book(), id: 'n', host: host, onDelete: () {})));
  }

  Future<void> press(WidgetTester tester, Offset at) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.moveTo(at);
    await tester.pump(const Duration(milliseconds: 300)); // hover fades the band in
    await mouse.down(at);
    await mouse.up();
    await tester.pump();
  }

  testWidgets('the band moves the note', (tester) async {
    await pumpNote(tester);
    await press(tester, const Offset(140, 18));
    expect(host.moves, ['move']);
  });

  testWidgets('each edge and corner resizes from that edge', (tester) async {
    await pumpNote(tester);
    await press(tester, const Offset(276, 276));
    await press(tester, const Offset(4, 276));
    await press(tester, const Offset(140, 277));
    await press(tester, const Offset(277, 140));
    expect(host.moves, ['southEast', 'southWest', 'south', 'east']);
  });
}
