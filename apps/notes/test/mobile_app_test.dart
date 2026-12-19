import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/ui/mobile/mobile_app.dart';
import 'package:klaku_notes/src/ui/mobile/mobile_app_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  late NoteStore store;
  late MobileAppViewModel app;
  late int left;

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_mobile_app_widget_test');
      addTearDown(() => root.delete(recursive: true));
      store = await NoteStore.open(
        NoteFiles(
          fs: const LocalFileSystem(),
          folder: '${root.path}/Notes',
          layoutPath: '${root.path}/state/notes.json',
        ),
      );
    });
    addTearDown(() => store.dispose());
    left = 0;
    app = MobileAppViewModel(
      store: store,
      settings: SettingsStore.memory(),
      changeNotesFolder: (_) async {},
      leave: () => left++,
    );
    addTearDown(app.dispose);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MobileApp(viewModel: app));
  }

  testWidgets('it opens on a new note, and Back closes it and leaves', (tester) async {
    await pumpApp(tester);
    expect(find.text('Take a note…'), findsOneWidget);
    await tester.enterText(find.byType(KTextField), 'Groceries');

    // Android's back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.note, isNull);
    expect(left, 1);
    expect(store.notes.single.text, 'Groceries', reason: 'kept, having words');
    // Past the wait before the file is named for its title.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("the note's back button leaves too, and an empty note is not kept", (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(app.note, isNull);
    expect(left, 1);
    expect(store.notes, isEmpty);
  });

  testWidgets('new note starts another in its place', (tester) async {
    await pumpApp(tester);
    final first = app.note!.id;
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(app.note!.id, isNot(first));
    expect(left, 0);
  });

  testWidgets("the settings open from the note's menu, without start at login, and Back closes them", (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Colour of new notes'), findsOneWidget);
    expect(find.text('Start at login'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.settingsPage, isNull);
    expect(app.note, isNotNull, reason: 'back on the note');
    expect(left, 0);
  });
}
