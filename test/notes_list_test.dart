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

  group('the notes folder', () {
    Future<List<Directory>> pumpList(WidgetTester tester, {Future<void> Function(Directory)? onChange}) async {
      late NoteStore store;
      await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('klaku_notes_folder_test');
        addTearDown(() => root.delete(recursive: true));
        store = await NoteStore.open(
          NoteFiles(notesDir: Directory('${root.path}/Notes'), layoutFile: File('${root.path}/notes.json')),
        );
      });
      final chosen = <Directory>[];
      tester.view.physicalSize = const Size(500, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: NotesList(
          viewModel: NotesListViewModel(store: store),
          onNew: () {},
          onOpen: (_) {},
          onDelete: (_) {},
          notesFolder: Directory('/somewhere/Notes'),
          onChangeFolder: onChange ?? (dir) async => chosen.add(dir),
        ),
      ));
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notes folder…'));
      await tester.pumpAndSettle();
      return chosen;
    }

    testWidgets('the menu shows where the notes are, and changes it', (tester) async {
      final chosen = await pumpList(tester);
      expect(find.text('/somewhere/Notes'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '/elsewhere');
      await tester.tap(find.text('Use this folder'));
      await tester.pumpAndSettle();
      expect([for (final d in chosen) d.path], ['/elsewhere']);
      expect(find.text('Use this folder'), findsNothing, reason: 'the dialog closes');
    });

    testWidgets('a folder that cannot be used says why, and the dialog stays', (tester) async {
      await pumpList(tester, onChange: (dir) async => throw const FileSystemException('no', '/nope', OSError('Permission denied', 13)));
      await tester.enterText(find.byType(TextField).last, '/nope');
      await tester.tap(find.text('Use this folder'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Permission denied'), findsOneWidget);
      expect(find.text('Use this folder'), findsOneWidget);
    });
  });
}
