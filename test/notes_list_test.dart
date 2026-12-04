import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_view_model.dart';

void main() {
  testWidgets('riffling down the deck: titles stay put, and the next card meets the pointer', (tester) async {
    late NoteStore store;
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_notes_deck_test');
      addTearDown(() => root.delete(recursive: true));
      store = await NoteStore.open(
        NoteFiles(notesDir: Directory('${root.path}/Notes'), layoutFile: File('${root.path}/notes.json')),
      );
      // Oldest first, so the deck reads One, Two, Three, Four.
      // Two runs far past its square; the rest are short.
      for (final title in ['Four', 'Three', 'Two', 'One']) {
        final body = title == 'Two' ? List.filled(60, 'more').join('\n') : 'line a';
        store.setText(store.create().id, '$title\n$body');
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    });
    final list = NotesListViewModel(store: store);
    final opened = <String>[];
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: NotesList(viewModel: list, onNew: () {}, onOpen: opened.add, onDelete: (_) {})),
    );

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    final rest = {for (final t in ['One', 'Two', 'Three', 'Four']) t: top(t)};
    final step = rest['Two']! - rest['One']!;
    expect(step, greaterThan(0));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset(180, rest['One']!));
    await tester.pumpAndSettle();
    expect(top('One'), rest['One'], reason: 'the raised card keeps its place');
    expect(top('Two'), greaterThan(rest['Two']!), reason: 'the cards below make room');

    // One title further down is the next card, wherever it is drawn just now.
    await mouse.moveTo(Offset(180, rest['Two']!));
    await tester.pumpAndSettle();
    expect(top('One'), rest['One']);
    expect(top('Two'), rest['Two'], reason: 'the next card slid up to meet the pointer');
    expect(top('Three'), greaterThan(rest['Three']!));

    await mouse.down(Offset(180, rest['Two']!));
    await mouse.up();
    await tester.pump();
    expect(opened, [store.notes[1].id]);

    // Every card is a square; one too long for it is cut off, and raising it
    // opens it to the edge of its square and no further.
    final side = tester.getSize(find.byType(NotesList)).width - 32;
    final longBody = tester.renderObject<RenderParagraph>(find.textContaining('more\nmore'));
    expect(longBody.didExceedMaxLines, isTrue);
    expect(top('Three') - rest['Three']!, moreOrLessEquals(side - step + 8));

    await mouse.moveTo(Offset(180, rest['One']!));
    await tester.pumpAndSettle();
    expect(top('Two') - rest['Two']!, lessThan(side / 2), reason: 'a short note opens only as far as its words');

    await mouse.removePointer();
    await tester.pumpAndSettle();
    expect(top('Three'), rest['Three'], reason: 'the deck lies flat again once the pointer leaves');

    list.dispose();
    store.dispose();
  });
}
