import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_view_model.dart';

void main() {
  /// A store holding notes titled [titles], the first newest; each has
  /// [body] under its title.
  Future<NoteStore> storeOf(WidgetTester tester, List<String> titles, {String body = 'line a'}) async {
    late NoteStore store;
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_notes_deck_test');
      addTearDown(() => root.delete(recursive: true));
      store = await NoteStore.open(
        NoteFiles(notesDir: Directory('${root.path}/Notes'), layoutFile: File('${root.path}/notes.json')),
      );
      for (final title in titles.reversed) {
        store.setText(store.create().id, '$title\n$body');
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    });
    return store;
  }

  testWidgets('the deck lies still: each card shows its title and one line, and the pointer moves nothing', (tester) async {
    final store = await storeOf(tester, ['One', 'Two', 'Three'], body: '${List.filled(30, 'long').join(' ')}\nsecond line');
    final opened = <String>[];
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: NotesList(viewModel: NotesListViewModel(store: store), onNew: () {}, onOpen: opened.add, onDelete: (_) {})),
    );

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    final rest = {for (final t in ['One', 'Two', 'Three']) t: top(t)};
    final stride = rest['Two']! - rest['One']!;
    expect(rest['Three']! - rest['Two']!, stride, reason: 'cards lie at an even step');

    // Covered cards show one line, cut short; the last shows more.
    final bodies = tester.widgetList<RichText>(find.byType(RichText))
        .where((t) => t.text.toPlainText().startsWith('long'))
        .toList();
    expect([for (final b in bodies) b.maxLines], [1, 1, greaterThan(1)]);
    expect(bodies.first.overflow, TextOverflow.ellipsis);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset(180, rest['One']!));
    await tester.pump(const Duration(milliseconds: 500));
    expect({for (final t in rest.keys) t: top(t)}, rest, reason: 'nothing moves under the pointer');

    // A card is opened from its strip, the line under its title included.
    await mouse.down(Offset(180, rest['Two']! + stride / 2));
    await mouse.up();
    await tester.pump();
    expect(opened, [store.notes[1].id]);
  });

  testWidgets('frameless, the list offers close, a strip to drag and edges to resize', (tester) async {
    final store = await storeOf(tester, ['One']);
    final calls = <String>[];
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: NotesList(
        viewModel: NotesListViewModel(store: store),
        onNew: () {},
        onOpen: (_) {},
        onDelete: (_) {},
        onClose: () => calls.add('close'),
        onBeginMove: () => calls.add('move'),
        onBeginResize: (edge) => calls.add(edge.name),
      ),
    ));
    expect(find.text('Klaku Notes'), findsNothing);
    final search = tester.getRect(find.byType(TextField));
    expect(tester.getCenter(find.byTooltip('New note')).dy, closeTo(search.center.dy, 1), reason: 'on the search line');

    await tester.tap(find.byTooltip('Close'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    for (final at in [Offset(search.left + 20, search.top - 6), const Offset(358, 320)]) {
      await mouse.down(at);
      await mouse.up();
    }
    expect(calls, ['close', 'move', 'east']);
  });

  testWidgets('with a frame, none of that is drawn', (tester) async {
    final store = await storeOf(tester, ['One']);
    await tester.pumpWidget(MaterialApp(
      home: NotesList(viewModel: NotesListViewModel(store: store), onNew: () {}, onOpen: (_) {}, onDelete: (_) {}),
    ));
    expect(find.byTooltip('Close'), findsNothing);
  });

  testWidgets('a window too narrow for a card lays out without failing', (tester) async {
    late NoteStore store;
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_notes_narrow_test');
      addTearDown(() => root.delete(recursive: true));
      store = await NoteStore.open(
        NoteFiles(notesDir: Directory('${root.path}/Notes'), layoutFile: File('${root.path}/notes.json')),
      );
      store.setText(store.create().id, 'Title\nbody');
    });
    // A window manager maps a window at a sliver before giving it its size.
    tester.view.physicalSize = const Size(20, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: NotesList(viewModel: NotesListViewModel(store: store), onNew: () {}, onOpen: (_) {}, onDelete: (_) {})),
    );
    expect(tester.takeException(), isNot(isA<AssertionError>()));
  });

  testWidgets('the menu brings up the settings', (tester) async {
    final store = await storeOf(tester, ['One']);
    var shown = 0;
    await tester.pumpWidget(MaterialApp(
      home: NotesList(
        viewModel: NotesListViewModel(store: store),
        onNew: () {},
        onOpen: (_) {},
        onDelete: (_) {},
        onShowSettings: () => shown++,
      ),
    ));
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings…'));
    await tester.pumpAndSettle();
    expect(shown, 1);
  });
}
