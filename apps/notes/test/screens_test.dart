import 'package:file/memory.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:klaku_ui/testing.dart';
import 'package:klaku_window/klaku_window.dart';

/// Every screen of Notes, light and dark, as goldens in `test/screens/`.
void main() {
  const text = '# Groceries\n- [ ] **milk**\n- [x] bread\n\n> for the weekend\n\nSee https://klaku.org and `code`.';

  testScreens('on a phone: the list, a note, the menu and the settings', (tester, scheme) async {
    // In memory, at a path that reads the same each run.
    late NoteStore store;
    await tester.runAsync(() async {
      store = await NoteStore.open(
        NoteFiles(
          fs: MemoryFileSystem(),
          folder: '/home/you/Notes',
          layoutPath: '/home/you/.local/state/klaku/notes/notes.json',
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
    await expectScreen(tester, 'phone_empty', scheme);

    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(KTextField), text);
    await expectScreen(tester, 'phone_note', scheme);

    await tester.binding.handlePopRoute();
    await expectScreen(tester, 'phone_list', scheme);

    await tester.tap(find.byTooltip('More'));
    await expectScreen(tester, 'phone_menu', scheme);
    await tester.tap(find.text('Settings'));
    await expectScreen(tester, 'phone_settings', scheme);

    // Past the wait before the file is named for its title.
    await tester.pump(const Duration(seconds: 3));
  });

  for (final color in [NoteColor.values.first, NoteColor.values.last]) {
    testScreens("on the desktop: a ${color.name} note's window", (tester, scheme) async {
      tester.view.physicalSize = const Size(320, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        KlakuApp(
          id: 'test',
          home: NotePage(
            viewModel: NoteViewModel(book: _Book(text, color), id: 'n', host: _Host()),
            onDelete: () {},
          ),
        ),
      );
      await expectScreen(tester, 'desktop_note_${color.name}', scheme);
    });
  }
}

class _Book extends NoteBook {
  _Book(String text, NoteColor color) : note = Note(id: 'n', text: text, color: color);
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
