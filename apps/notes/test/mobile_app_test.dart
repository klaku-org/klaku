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
    app = MobileAppViewModel(store: store, settings: SettingsStore.memory(), changeNotesFolder: (_) async {});
    addTearDown(app.dispose);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MobileApp(viewModel: app));
  }

  testWidgets('+ opens a new note over the list, and Back returns to it', (tester) async {
    await pumpApp(tester);
    expect(find.text('No notes yet. Press + to start one.'), findsOneWidget);

    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(find.text('Take a note…'), findsOneWidget);
    await tester.enterText(find.byType(KTextField), 'Groceries');

    // Android's back.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.note, isNull);
    expect(find.text('Take a note…'), findsNothing);
    expect(find.text('Groceries'), findsWidgets, reason: 'the list shows the note just written');
    // Past the wait before the file is named for its title.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("a note's back button returns to the list", (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(app.note, isNull);
    expect(find.text('Take a note…'), findsNothing);
  });

  testWidgets('the settings open from the list menu, without start at login', (tester) async {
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
  });
}
