import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/extension_note_book.dart';
import 'package:klaku_notes/src/data/services/extension_storage.dart';
import 'package:klaku_notes/src/domain/note_color.dart';

class _Storage implements ExtensionStorage {
  final records = <String, ({String text, String? color})>{'n': (text: 'saved', color: 'blue')};
  final calls = <String>[];
  Completer<void>? gate;

  @override
  Future<({String text, String? color})> read(String id) async {
    calls.add('read $id');
    await gate?.future;
    return records[id] ?? (text: '', color: null);
  }

  @override
  Future<void> write(String id, {required String text, required String color}) async {
    calls.add('write $id');
    records[id] = (text: text, color: color);
  }

  @override
  Future<void> delete(String id) async => calls.add('delete $id');

  @override
  Future<void> spawnBeside(String id) async => calls.add('spawn $id');
}

void main() {
  const settled = Duration(milliseconds: 400);
  late _Storage storage;
  late ExtensionNoteBook book;

  setUp(() {
    storage = _Storage();
    book = ExtensionNoteBook(storage);
  });
  tearDown(() => book.dispose());

  test('frames showing the same note fetch it once', () async {
    storage.gate = Completer();
    final first = book.load('n'), second = book.load('n');
    storage.gate!.complete();
    final [a, b] = await Future.wait([first, second]);
    expect(identical(a, b), isTrue);
    expect(a.text, 'saved');
    expect(a.color, NoteColor.blue);
    await book.load('n');
    expect(storage.calls, ['read n']);
  });

  test('a burst of edits is written once it settles', () async {
    await book.load('n');
    book
      ..setText('n', 'a')
      ..setText('n', 'ab')
      ..setColor('n', NoteColor.pink);
    await Future<void>.delayed(settled);
    expect(storage.calls.where((c) => c.startsWith('write')), ['write n']);
    expect(storage.records['n'], (text: 'ab', color: 'pink'));
  });

  test('deleting drops an edit still waiting to be written', () async {
    await book.load('n');
    book.setText('n', 'never saved');
    await book.delete('n');
    await Future<void>.delayed(settled);
    expect(storage.calls, ['read n', 'delete n']);
    expect(book['n'], isNull);
  });
}
