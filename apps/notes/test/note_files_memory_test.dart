import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';

/// Notes on an in-memory file system, as the web demo stores them: the same
/// rules as on disk, without a folder watcher to rely on.
void main() {
  late NoteFiles files;

  setUp(() => files = NoteFiles(fs: MemoryFileSystem(), folder: '/Notes', layoutPath: '/state/notes.json'));

  test('a note is written under its title and renamed when the title settles', () async {
    final store = await NoteStore.open(files)
      ..watchFolder();
    addTearDown(store.dispose);
    final id = store.create().id;
    store.setText(id, '# Groceries\nmilk');
    await store.flush();
    expect(store.pathOf(id), '/Notes/Groceries.md');

    store.setText(id, '# Shopping\nmilk');
    await store.flush();
    expect(store.pathOf(id), '/Notes/Shopping.md');
    expect([for (final n in await files.readNotes()) n.name], ['Shopping.md']);
  });

  test('notes and their layout are read back as they were left', () async {
    await files.writeNote('Groceries.md', 'Groceries\nmilk');
    await files.writeLayouts({
      'Groceries.md': {'color': 'green', 'open': true, 'width': 260.0, 'height': 240.0, 'x': 40.0, 'y': 50.0},
    });
    final store = await NoteStore.open(files);
    final note = store.notes.single;
    expect(
      [note.text, note.color.name, note.open, note.position],
      ['Groceries\nmilk', 'green', true, const Offset(40, 50)],
    );
  });

  test('a folder that cannot be watched reports nothing', () async {
    expect(await files.watchNotes().toList(), isEmpty);
  });
}
