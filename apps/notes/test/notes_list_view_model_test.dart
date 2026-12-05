import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/ui/notes_list/notes_list_view_model.dart';

void main() {
  late Directory root;
  late NoteStore store;
  late NotesListViewModel list;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_notes_list_test');
    store = await NoteStore.open(
      NoteFiles(fs: const LocalFileSystem(), folder: '${root.path}/Notes', layoutPath: '${root.path}/state/notes.json'),
    );
    list = NotesListViewModel(store: store);
  });
  tearDown(() async {
    list.dispose();
    store.dispose();
    await root.delete(recursive: true);
  });

  List<String> shown() => [for (final note in list.notes) note.text];

  test('lists notes with words, newest last', () async {
    store.create();
    store.setText(store.create().id, 'Older');
    await Future<void>.delayed(const Duration(milliseconds: 2));
    store.setText(store.create().id, 'Newer');
    expect(shown(), ['Older', 'Newer']);
  });

  test('search ignores case and surrounding space, and speaks up once', () {
    store
      ..setText(store.create().id, 'Buy MILK')
      ..setText(store.create().id, 'Call Sam');
    var changes = 0;
    list.addListener(() => changes++);

    list.search('  milk ');
    list.search('milk');
    expect(shown(), ['Buy MILK']);
    expect(list.isSearching, isTrue);
    expect(changes, 1);

    list.search('');
    expect(shown(), hasLength(2));
  });
}
