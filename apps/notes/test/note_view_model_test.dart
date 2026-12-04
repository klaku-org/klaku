import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_book.dart';
import 'package:klaku_notes/src/domain/note.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/domain/note_edge.dart';
import 'package:klaku_notes/src/ui/core/note_host.dart';
import 'package:klaku_notes/src/ui/note/note_view_model.dart';

class _Book extends NoteBook {
  final notes = {'a': Note(id: 'a', text: 'first'), 'b': Note(id: 'b')};
  @override
  Note? operator [](String id) => notes[id];
  @override
  void setText(String id, String text) {
    notes[id] = notes[id]!.copyWith(text: text);
    notifyListeners();
  }

  @override
  void setColor(String id, NoteColor color) {
    notes[id] = notes[id]!.copyWith(color: color);
    notifyListeners();
  }
}

class _Host extends ChangeNotifier implements NoteHost {
  final titles = <String>[];
  @override
  bool isActive = false;
  @override
  bool get canDrag => true;
  @override
  void beginMove(BuildContext context) {}
  @override
  void beginResize(BuildContext context, NoteEdge edge) {}
  @override
  void setTitle(String title) => titles.add(title);
}

void main() {
  late _Book book;
  late _Host host;
  late NoteViewModel note;
  late int changes;

  setUp(() {
    book = _Book();
    host = _Host();
    note = NoteViewModel(book: book, id: 'a', host: host);
    changes = 0;
    note.addListener(() => changes++);
  });
  tearDown(() => note.dispose());

  test('the host is retitled only when the first line changes', () {
    note
      ..setText('first\nmore')
      ..setText('second\nmore');
    expect(host.titles, ['second']);
  });

  test('speaks up for its own note and its host, not for other notes', () {
    book.setText('b', 'elsewhere');
    expect(changes, 0);
    note.setColor(NoteColor.pink);
    expect(note.note!.color, NoteColor.pink);
    host
      ..isActive = true
      ..notifyListeners();
    expect(changes, 2);
    expect(note.isActive, isTrue);
  });

  test('deleting asks first only when there are words to lose', () {
    expect(note.deleteNeedsConfirmation, isTrue);
    note.setText('  ');
    expect(note.deleteNeedsConfirmation, isFalse);
  });
}
