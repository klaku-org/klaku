import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_notes/src/data/repositories/note_book.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/domain/note.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/ui/core/note_host.dart';
import 'package:klaku_notes/src/ui/mobile/mobile_app.dart';
import 'package:klaku_notes/src/ui/mobile/mobile_app_view_model.dart';
import 'package:klaku_notes/src/ui/note/note_page.dart';
import 'package:klaku_notes/src/ui/note/note_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

/// Notes as an agent, or a screen reader, has it: every screen usable
/// through its semantics.
void main() {
  const text = '# Groceries\n- [ ] **milk**\n- [x] bread\n\nSee https://klaku.org';

  testWidgets('on a phone: the list, a note, the menu and the settings', (tester) async {
    late NoteStore store;
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp('klaku_notes_agent_test');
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
    final app = MobileAppViewModel(store: store, settings: SettingsStore.memory(), changeNotesFolder: (_) async {});
    addTearDown(app.dispose);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MobileApp(viewModel: app));

    // Empty.
    await expectAgentReady(tester);

    // A note open over the list.
    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(KTextField), text);
    await tester.pump();
    await expectAgentReady(tester);

    // The list, with the note in it.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await expectAgentReady(tester);

    // Its menu, and the settings.
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);

    // Past the wait before the file is named for its title.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets("on the desktop: a note's window", (tester) async {
    tester.view.physicalSize = const Size(320, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: NotePage(
          viewModel: NoteViewModel(book: _Book(text), id: 'n', host: _Host()),
          onDelete: () {},
        ),
      ),
    );
    await expectAgentReady(tester);

    // A task's box is called by its words, without their emphasis.
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('milk'), findsOneWidget);
    expect(find.bySemanticsLabel('bread'), findsOneWidget);
    semantics.dispose();
  });
}

class _Book extends NoteBook {
  _Book(String text) : note = Note(id: 'n', text: text);
  Note note;
  @override
  Note? operator [](String id) => id == 'n' ? note : null;
  @override
  void setText(String id, String text) => note = note.copyWith(text: text);
  @override
  void setColor(String id, NoteColor color) => note = note.copyWith(color: color);
}

class _Host extends ChangeNotifier implements NoteHost {
  @override
  bool get isActive => true;
  @override
  bool get canDrag => true;
  @override
  void beginMove(BuildContext context) {}
  @override
  void beginResize(BuildContext context, WindowEdge edge) {}
  @override
  void setTitle(String title) {}
}
