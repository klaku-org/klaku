import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/domain/note_color.dart';

void main() {
  late Directory root;
  late Directory notesDir;
  late File layoutFile;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_notes_test');
    notesDir = Directory('${root.path}/Notes');
    layoutFile = File('${root.path}/state/notes.json');
  });
  tearDown(() => root.delete(recursive: true));

  Future<NoteStore> open() => NoteStore.open(NoteFiles(notesDir: notesDir, layoutFile: layoutFile));

  test('a note is its text in a .txt, and its layout survives a restart', () async {
    final store = await open();
    final id = store.create().id;
    store
      ..setText(id, 'Buy milk\nand eggs')
      ..setColor(id, NoteColor.blue)
      ..setFrame(id, size: const Size(400, 250), position: const Offset(10, 20));
    await store.flush();

    expect(await File('${notesDir.path}/$id.txt').readAsString(), 'Buy milk\nand eggs');

    final reopened = await open();
    final note = reopened[id]!;
    expect(note.title, 'Buy milk');
    expect(note.color, NoteColor.blue);
    expect(note.size, const Size(400, 250));
    expect(note.position, const Offset(10, 20));
    expect(note.open, isTrue);
  });

  test('an empty note leaves nothing on disk, and emptying one removes it', () async {
    final store = await open();
    final blank = store.create().id;
    final written = store.create().id;
    store.setText(written, 'something');
    await store.flush();
    expect(File('${notesDir.path}/$blank.txt').existsSync(), isFalse);

    store.setText(written, '   ');
    await store.flush();
    expect(File('${notesDir.path}/$written.txt').existsSync(), isFalse);
  });

  test('a broken layout file costs colour, not notes', () async {
    await notesDir.create(recursive: true);
    await File('${notesDir.path}/abc.txt').writeAsString('kept');
    await layoutFile.parent.create(recursive: true);
    await layoutFile.writeAsString('{not json');

    final store = await open();
    expect(store['abc']!.text, 'kept');
    expect(store['abc']!.color, NoteColor.yellow);
  });

  test('delete removes the file', () async {
    final store = await open();
    final id = store.create().id;
    store.setText(id, 'gone soon');
    await store.flush();
    await store.delete(id);
    expect(File('${notesDir.path}/$id.txt').existsSync(), isFalse);
    expect(store[id], isNull);
  });

  group('watching the folder', () {
    /// Waits for [condition], which the folder's events make true in time.
    Future<void> eventually(bool Function() condition) async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (!condition()) {
        if (DateTime.now().isAfter(deadline)) fail('timed out');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    Future<NoteStore> watching() async {
      final store = await open();
      store.watchFolder();
      addTearDown(store.dispose);
      // Let the watch start before anything changes.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      return store;
    }

    test('an edit made by another program shows up', () async {
      final seeded = await open();
      final id = seeded.create().id;
      seeded.setText(id, 'before');
      await seeded.flush();

      final store = await watching();
      await File('${notesDir.path}/$id.txt').writeAsString('after');
      await eventually(() => store[id]!.text == 'after');
    });

    test('a file added becomes a note; a file deleted takes its note away', () async {
      final store = await watching();
      final file = File('${notesDir.path}/from-elsewhere.txt');
      await file.writeAsString('synced in');
      await eventually(() => store['from-elsewhere']?.text == 'synced in');
      await file.delete();
      await eventually(() => store['from-elsewhere'] == null);
    });

    test('typing not yet written wins over the disk, and is written over it', () async {
      final store = await watching();
      final id = store.create().id;
      store.setText(id, 'typed');
      await store.flush();

      store.setText(id, 'typed more');
      await File('${notesDir.path}/$id.txt').writeAsString('changed elsewhere');
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(store[id]!.text, 'typed more');
      await eventually(() => File('${notesDir.path}/$id.txt').readAsStringSync() == 'typed more');
    });

    test('its own writes change nothing', () async {
      final store = await watching();
      final id = store.create().id;
      store.setText(id, 'mine');
      var changes = 0;
      store.addListener(() => changes++);
      await store.flush();
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(changes, 0);
      expect(store[id]!.text, 'mine');
    });
  });
}
