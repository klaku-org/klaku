import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/desktop_entry_autostart.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/domain/settings.dart';
import 'package:klaku_notes/src/ui/settings/settings_page.dart';
import 'package:klaku_notes/src/ui/settings/settings_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  late SettingsStore store;
  late Autostart autostart;
  late List<String> chosen;

  Future<void> pumpSettings(WidgetTester tester, {Future<void> Function(String)? onChange}) async {
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_settings_page_test');
      addTearDown(() => root.delete(recursive: true));
      autostart = DesktopEntryAutostart(
        File('${root.path}/autostart/org.klaku.Notes.desktop'),
        executable: '/bin/klaku_notes',
      );
    });
    store = SettingsStore.memory();
    chosen = [];
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: SettingsPage(
          viewModel: SettingsViewModel(
            settings: store,
            autostart: autostart,
            notesFolder: '/somewhere/Notes',
            changeNotesFolder: onChange ?? (dir) async => chosen.add(dir),
          ),
        ),
      ),
    );
  }

  testWidgets('choosing a colour and a text size changes them at once', (tester) async {
    await pumpSettings(tester);
    await tester.tap(find.bySemanticsLabel('blue'));
    await tester.tap(find.text('Large'));
    await tester.pump();
    expect(store.settings.defaultColor, NoteColor.blue);
    expect(store.settings.textSize, TextSize.large);
  });

  testWidgets('the switch turns starting at login on and off', (tester) async {
    await pumpSettings(tester);
    await tester.runAsync(() async {
      await tester.tap(find.byType(KSwitch));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(autostart.isEnabled, isTrue);
    expect(tester.widget<KSwitch>(find.byType(KSwitch)).value, isTrue);
  });

  group('the notes folder', () {
    Future<void> openDialog(WidgetTester tester) async {
      expect(find.text('/somewhere/Notes'), findsOneWidget);
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows where the notes are, and changes it', (tester) async {
      await pumpSettings(tester);
      await openDialog(tester);
      await tester.enterText(find.byType(KTextField).last, '/elsewhere');
      await tester.tap(find.text('Use this folder'));
      await tester.pumpAndSettle();
      expect(chosen, ['/elsewhere']);
      expect(find.text('Use this folder'), findsNothing, reason: 'the dialog closes');
    });

    testWidgets('a folder that cannot be used says why, and the dialog stays', (tester) async {
      await pumpSettings(tester, onChange: (dir) async => throw const NoteFilesException('Permission denied'));
      await openDialog(tester);
      await tester.enterText(find.byType(KTextField).last, '/nope');
      await tester.tap(find.text('Use this folder'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Permission denied'), findsOneWidget);
      expect(find.text('Use this folder'), findsOneWidget);
    });
  });
}
