import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_page.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_view.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_view_model.dart';

void main() {
  /// A store holding notes titled [titles], the last newest; each has
  /// [body] under its title.
  Future<NoteStore> storeOf(WidgetTester tester, List<String> titles, {String body = 'line a'}) async {
    late NoteStore store;
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_notes_deck_test');
      addTearDown(() => root.delete(recursive: true));
      store = await NoteStore.open(
        NoteFiles(fs: const LocalFileSystem(), folder: '${root.path}/Notes', layoutPath: '${root.path}/notes.json'),
      );
      for (final title in titles) {
        store.setText(store.create().id, '$title\n$body');
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
    });
    return store;
  }

  Widget listOf(NoteStore store, {ValueChanged<String>? onOpen, ValueChanged<String>? onDelete, VoidCallback? onNew, VoidCallback? onShowSettings}) =>
      KlakuApp(id: 'test',
        themeMode: KThemeMode.light,
        home: NotesListPage(
          viewModel: NotesListViewModel(store: store),
          onNew: onNew ?? () {},
          onOpen: onOpen ?? (_) {},
          onDelete: onDelete ?? (_) {},
          onShowSettings: onShowSettings,
        ),
      );

  testWidgets('a row a note, newest first, each opened by a click', (tester) async {
    final store = await storeOf(tester, ['One', 'Two', 'Three'], body: '- [ ] **milk**\nbread');
    final opened = <String>[];
    await tester.pumpWidget(listOf(store, onOpen: opened.add));

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('Three'), lessThan(top('Two')));
    expect(top('Two'), lessThan(top('One')));
    expect(find.text('Just now · milk · bread'), findsNWidgets(3), reason: 'when, then the body, its marks taken out');
    expect(find.text('3'), findsOneWidget, reason: 'the count beside the title');

    await tester.tap(find.text('Two'));
    expect(opened, [store.notes[1].id]);
  });

  testWidgets("a right click offers to open or delete that note", (tester) async {
    final store = await storeOf(tester, ['One', 'Two']);
    final opened = <String>[];
    await tester.pumpWidget(listOf(store, onOpen: opened.add));
    await tester.tapAt(tester.getCenter(find.text('One')), buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open note'));
    await tester.pumpAndSettle();
    expect(opened, [store.notes[0].id]);
  });

  testWidgets('frameless, the list offers close, a strip to drag and edges to resize', (tester) async {
    final store = await storeOf(tester, ['One']);
    final calls = <String>[];
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KlakuApp(id: 'test',
      home: NotesListPage(
        viewModel: NotesListViewModel(store: store),
        onNew: () {},
        onOpen: (_) {},
        onDelete: (_) {},
        onClose: () => calls.add('close'),
        onBeginMove: () => calls.add('move'),
        onBeginResize: (edge) => calls.add(edge.name),
      ),
    ));
    expect(tester.getCenter(find.byTooltip('Close')).dy, moreOrLessEquals(tester.getCenter(find.text('notes')).dy, epsilon: 0.5), reason: 'on the title\'s line, as a dialog header has it');
    expect(tester.getRect(find.text('notes')).top, lessThan(40), reason: 'no bar above the title');

    await tester.tap(find.byTooltip('Close'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    for (final at in const [Offset(180, 18), Offset(358, 320)]) {
      await mouse.down(at);
      await mouse.up();
    }
    expect(calls, ['close', 'move', 'east']);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('search opens under the title, narrows the list, and Escape puts it away', (tester) async {
    final store = await storeOf(tester, ['Groceries', 'Plumber']);
    await tester.pumpWidget(listOf(store));
    expect(find.byType(KTextField), findsNothing);

    await tester.tap(find.byTooltip('Search'));
    await tester.pump();
    await tester.enterText(find.byType(KTextField), 'groc');
    await tester.pump();
    expect(find.text('Plumber'), findsNothing);
    expect(find.text('Groceries'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byType(KTextField), findsNothing);
    expect(find.text('Plumber'), findsOneWidget, reason: 'put away, search is cleared');
  });

  testWidgets('search again puts it away, and starts no note', (tester) async {
    final store = await storeOf(tester, ['One']);
    var created = 0;
    await tester.pumpWidget(listOf(store, onNew: () => created++));
    await tester.tap(find.byTooltip('Search'));
    await tester.pump();
    await tester.pump();
    // A mouse press anywhere but the field takes its focus, on the desktop,
    // and an empty field shuts then; the press must not land elsewhere.
    final click = await tester.startGesture(tester.getCenter(find.byTooltip('Search')), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await click.up();
    await tester.pump();
    expect(find.byType(KTextField), findsNothing);
    expect(created, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('with a frame, none of that is drawn', (tester) async {
    final store = await storeOf(tester, ['One']);
    await tester.pumpWidget(listOf(store));
    expect(find.byTooltip('Close'), findsNothing);
  });

  testWidgets('a window too narrow for a row lays out without failing', (tester) async {
    final store = await storeOf(tester, ['Title']);
    // A window manager maps a window at a sliver before giving it its size.
    tester.view.physicalSize = const Size(20, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(listOf(store));
    expect(tester.takeException(), isNot(isA<AssertionError>()));
  });

  testWidgets('the menu brings up the settings', (tester) async {
    final store = await storeOf(tester, ['One']);
    var shown = 0;
    await tester.pumpWidget(listOf(store, onShowSettings: () => shown++));
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings…'));
    await tester.pumpAndSettle();
    expect(shown, 1);
  });

  test('a preview is the body, its marks taken out', () {
    expect(previewOf('Groceries\n- [x] oat milk\n- **bread**\n\n# Later\n`code` and *it*'), 'oat milk · bread · Later · code and it');
    expect(previewOf('Only a title'), '');
  });
}
