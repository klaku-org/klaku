import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_notes/src/data/repositories/note_book.dart';
import 'package:klaku_notes/src/domain/note.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/ui/core/note_host.dart';
import 'package:klaku_notes/src/ui/note/note_page.dart';
import 'package:klaku_notes/src/ui/note/note_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

class _Book extends NoteBook {
  _Book([String text = 'hello']) : note = Note(id: 'n', text: text);
  Note note;
  @override
  Note? operator [](String id) => id == 'n' ? note : null;
  @override
  void setText(String id, String text) => note = note.copyWith(text: text);
  @override
  void setColor(String id, NoteColor color) => note = note.copyWith(color: color);

  /// Simulates another program changing the note's text.
  void editElsewhere(String text) {
    note = note.copyWith(text: text);
    notifyListeners();
  }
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
  void beginResize(BuildContext context, WindowEdge edge) => moves.add(edge.name);
  @override
  void setTitle(String title) {}
}

void main() {
  late _Host host;
  late _Book book;

  Future<void> pumpNote(WidgetTester tester, {String text = 'hello', Size size = const Size(280, 280)}) async {
    host = _Host();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: NotePage(
          viewModel: NoteViewModel(book: book = _Book(text), id: 'n', host: host),
          onDelete: () {},
        ),
      ),
    );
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

  testWidgets("the bar's icons end on the gutter the words start on", (tester) async {
    host = _Host();
    tester.view.physicalSize = const Size(280, 280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.compact,
        home: NotePage(
          viewModel: NoteViewModel(book: _Book('# Hi'), id: 'n', host: host),
          onNew: () {},
          onClose: () {},
          onDelete: () {},
        ),
      ),
    );
    final icons = find.byType(Icon);
    // Each glyph is 16px, centred in the box an Icon is given.
    final margin = KLayoutGrid.forWidth(280).margin;
    expect(tester.getCenter(icons.first).dx - 8, margin);
    expect(tester.getCenter(icons.last).dx + 8, 280 - margin);
  });

  testWidgets('each edge and corner resizes from that edge', (tester) async {
    await pumpNote(tester);
    await press(tester, const Offset(276, 276));
    await press(tester, const Offset(4, 276));
    await press(tester, const Offset(140, 277));
    await press(tester, const Offset(277, 140));
    expect(host.moves, ['southEast', 'southWest', 'south', 'east']);
  });

  testWidgets('the caret keeps to its line, through markers, code, headings and lists', (tester) async {
    const text =
        '# Big **bold**\nsome **bold** and `code` and *it* here\n- [ ] task\n- [x] done\n- item\n```\nx\n```\nend';
    // Wide enough that no line wraps.
    await pumpNote(tester, text: text, size: const Size(1000, 400));
    await tester.showKeyboard(find.byType(KTextField));
    final controller = tester.widget<KTextField>(find.byType(KTextField)).controller!;
    final editable = tester.state<EditableTextState>(find.byType(EditableText)).renderEditable;
    var lineStart = 0;
    for (final line in text.split('\n')) {
      final tops = <double>{};
      for (var at = lineStart; at <= lineStart + line.length; at++) {
        controller.selection = TextSelection.collapsed(offset: at);
        await tester.pump();
        tops.add(editable.getLocalRectForCaret(TextPosition(offset: at)).top);
      }
      expect(tops, hasLength(1), reason: 'caret tops along "$line": $tops');
      lineStart += line.length + 1;
    }
  });

  testWidgets('tapping a checkbox ticks the task', (tester) async {
    await pumpNote(tester, text: '- [ ] milk', size: const Size(600, 300));
    final box = find.byWidgetPredicate((w) => w is Semantics && w.properties.checked == false);
    expect(box, findsOneWidget);
    await tester.tap(box);
    await tester.pump();
    expect(tester.widget<KTextField>(find.byType(KTextField)).controller!.text, '- [x] milk');
  });

  testWidgets('Ctrl+B makes the selection bold', (tester) async {
    await pumpNote(tester, text: 'buy milk', size: const Size(600, 300));
    await tester.showKeyboard(find.byType(KTextField));
    final controller = tester.widget<KTextField>(find.byType(KTextField)).controller!;
    controller.selection = const TextSelection(baseOffset: 4, extentOffset: 8);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(controller.text, 'buy **milk**');
  });

  testWidgets('Enter carries a list on', (tester) async {
    await pumpNote(tester, text: '- milk', size: const Size(600, 300));
    await tester.showKeyboard(find.byType(KTextField));
    final controller = tester.widget<KTextField>(find.byType(KTextField)).controller!;
    controller.selection = const TextSelection.collapsed(offset: 6);
    await tester.pump();
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: '- milk\n', selection: TextSelection.collapsed(offset: 7)),
    );
    await tester.pump();
    expect(controller.text, '- milk\n- ');
  });

  testWidgets('an open note takes an edit made elsewhere, keeping the caret', (tester) async {
    await pumpNote(tester, text: 'hello', size: const Size(600, 300));
    await tester.showKeyboard(find.byType(KTextField));
    final controller = tester.widget<KTextField>(find.byType(KTextField)).controller!;
    controller.selection = const TextSelection.collapsed(offset: 2);
    book.editElsewhere('hello from elsewhere');
    await tester.pump();
    expect(controller.text, 'hello from elsewhere');
    expect(controller.selection, const TextSelection.collapsed(offset: 2));

    book.editElsewhere('h');
    await tester.pump();
    expect(controller.selection, const TextSelection.collapsed(offset: 1), reason: 'clamped to the new text');
  });
}
