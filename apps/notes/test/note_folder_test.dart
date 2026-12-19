import 'package:file/memory.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_notes/notes.dart';
import 'package:klaku_ui/klaku_ui.dart' show KPage;

void main() {
  late MemoryFileSystem fs;
  late NoteFolder folder;
  late int closed;

  setUp(() async {
    fs = MemoryFileSystem();
    await fs.file('/Notes/Groceries.md').create(recursive: true);
    await fs.file('/Notes/Groceries.md').writeAsString('# Groceries\nmilk');
    await fs.file('/Notes/photo.jpg').writeAsString('not a note');
    folder = await NoteFolder.open(fs, '/Notes');
    closed = 0;
  });

  List<String> names() => [for (final f in fs.directory('/Notes').listSync()) f.basename]..sort();

  /// Draws [note] in a tile's space, as another app would.
  Future<void> show(WidgetTester tester, OpenNote note) async {
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: Center(child: SizedBox.square(dimension: 320, child: note.build())),
      ),
    );
    await tester.pump();
  }

  /// Lets the note's writes and renames settle.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  testWidgets('a note opened by its file is edited where it is shown, and follows its title', (tester) async {
    final note = (await folder.note('/Notes/Groceries.md', onClose: () => closed++))!;
    addTearDown(note.dispose);
    await show(tester, note);
    expect(find.text('# Groceries\nmilk'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '# Shopping\nmilk');
    await settle(tester);
    expect(names(), ['Shopping.md', 'photo.jpg']);
    expect(note.path, '/Notes/Shopping.md');
    expect(fs.file('/Notes/Shopping.md').readAsStringSync(), '# Shopping\nmilk');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  });

  testWidgets('what is not a note in the folder is not opened', (tester) async {
    expect(await folder.note('/Notes/photo.jpg', onClose: () {}), isNull);
    expect(await folder.note('/Elsewhere/Groceries.md', onClose: () {}), isNull);
  });

  testWidgets('a new note is written once it has text, and one left empty leaves nothing', (tester) async {
    final empty = folder.create(onClose: () {});
    await show(tester, empty);
    await settle(tester);
    expect(empty.path, isNull);
    empty.dispose();
    expect(names(), ['Groceries.md', 'photo.jpg']);

    final note = folder.create(onClose: () {});
    addTearDown(note.dispose);
    await show(tester, note);
    await tester.enterText(find.byType(EditableText), '# Eggs');
    await settle(tester);
    expect(note.path, '/Notes/Eggs.md');
    expect(names(), ['Eggs.md', 'Groceries.md', 'photo.jpg']);
  });

  testWidgets('a note shown as a page is on its own paper', (tester) async {
    final note = (await folder.note('/Notes/Groceries.md', onClose: () {}))!;
    addTearDown(note.dispose);
    await tester.pumpWidget(KlakuApp(id: 'test', home: note.buildPage()));
    await tester.pump();
    final page = tester.widget<KPage>(find.byType(KPage));
    expect(page.background, isNotNull);
    expect(find.text('# Groceries\nmilk'), findsOneWidget);
  });
}
