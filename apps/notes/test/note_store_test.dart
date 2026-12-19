import 'dart:io';
import 'dart:ui';

import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart' show FolderLayoutFile;
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/domain/note.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_ui/klaku_ui.dart' show KSwatchName;

/// The file name format for a note without a title, e.g.
/// `Untitled 2026-12-08 14.32.md`.
final untitledFile = RegExp(r'^Untitled \d{4}-\d{2}-\d{2} \d{2}\.\d{2}\.md$');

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

  Future<NoteStore> open({bool adoptOldNames = false}) => NoteStore.open(
    NoteFiles(fs: const LocalFileSystem(), folder: notesDir.path, layoutPath: layoutFile.path),
    adoptOldNames: adoptOldNames,
  );

  /// The names of the files in the notes folder, excluding hidden ones.
  List<String> files() =>
      [for (final f in notesDir.listSync()) f.uri.pathSegments.last].where((n) => !n.startsWith('.')).toList()..sort();

  Note withText(NoteStore store, String text) => store.notes.firstWhere((n) => n.text == text);

  test('a note is a file named for its title, and its layout survives a restart', () async {
    final store = await open();
    final id = store.create().id;
    store
      ..setText(id, '# Buy milk\nand eggs')
      ..setColor(id, NoteColor.blue)
      ..setFrame(id, size: const Size(400, 250), position: const Offset(10, 20));
    await store.flush();

    expect(files(), ['Buy milk.md']);
    expect(await File('${notesDir.path}/Buy milk.md').readAsString(), '# Buy milk\nand eggs');

    final note = withText(await open(), '# Buy milk\nand eggs');
    expect(note.title, 'Buy milk');
    expect(note.color, NoteColor.blue);
    expect(note.size, const Size(400, 250));
    expect(note.position, const Offset(10, 20));
    expect(note.open, isTrue);
  });

  test('two notes of one title are told apart by a number', () async {
    final store = await open();
    for (final text in ['# Groceries\nmilk', '# Groceries\neggs', '# Groceries 2024\nbudget']) {
      store.setText(store.create().id, text);
    }
    await store.flush();
    expect(files(), ['Groceries 1.md', 'Groceries 2024.md', 'Groceries.md']);
  });

  test('a changed title renames the file, once it has settled', () async {
    final store = await open();
    final id = store.create().id;
    store.setText(id, '# G');
    await store.flush();
    expect(files(), ['G.md']);

    store
      ..setText(id, '# Gr')
      ..setText(id, '# Groceries\nmilk');
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(files(), ['G.md'], reason: 'the title may still be changing');
    await store.flush();
    expect(files(), ['Groceries.md']);
    expect(store.pathOf(id), '${notesDir.path}/Groceries.md');
  });

  test('a note without a title is named for when it was written, whatever its words', () async {
    final store = await open();
    final id = store.create().id;
    store.setText(id, 'Jane');
    await store.flush();
    final first = files().single;
    expect(first, matches(untitledFile));

    store.setText(id, 'Jane 07700 900123, call back Tues');
    await store.flush();
    expect(files(), [first], reason: 'its first line is its words, not a name');
    expect(store[id]!.title, 'Jane 07700 900123, call back Tues', reason: 'the list still names it by them');
  });

  test('given a title, an untitled note is renamed for it, and follows it', () async {
    final store = await open();
    final id = store.create().id;
    store.setText(id, 'Jane 07700 900123');
    await store.flush();
    store.setText(id, '# Jane\n07700 900123');
    await store.flush();
    expect(files(), ['Jane.md']);
    store.setText(id, '# Jane Doe\n07700 900123');
    await store.flush();
    expect(files(), ['Jane Doe.md']);
    store.setText(id, 'Jane Doe\n07700 900123');
    await store.flush();
    expect(files(), ['Jane Doe.md'], reason: 'losing its title, it keeps the name it has');
  });

  test('a file named some other way keeps its name', () async {
    await notesDir.create(recursive: true);
    await File('${notesDir.path}/My list.md').writeAsString('# Shopping');
    final store = await open();
    final id = withText(store, '# Shopping').id;
    store.setText(id, '# Shopping for Saturday');
    await store.flush();
    expect(files(), ['My list.md']);
  });

  test('notes named by time are renamed for their titles, layout and all', () async {
    await notesDir.create(recursive: true);
    await File('${notesDir.path}/20261204-120000-0a1b2.txt').writeAsString('# Old note\nbody');
    await File('${notesDir.path}/notes.txt').writeAsString('Not ours to rename');
    await layoutFile.parent.create(recursive: true);
    await layoutFile.writeAsString('{"notes": {"20261204-120000-0a1b2": {"color": "pink", "open": true}}}');

    final store = await open(adoptOldNames: true);
    expect(files(), ['Old note.md', 'notes.txt']);
    final note = withText(store, '# Old note\nbody');
    expect(note.color, NoteColor.pink);
    expect(note.open, isTrue);
    expect(withText(await open(), '# Old note\nbody').color, NoteColor.pink, reason: 'the layout moved with it');
  });

  test('opened by another app, names are left as they are, and no windows are kept', () async {
    await notesDir.create(recursive: true);
    await File('${notesDir.path}/20261204-120000-0a1b2.txt').writeAsString('# Old note\nbody');
    final store = await NoteStore.open(NoteFiles(fs: const LocalFileSystem(), folder: notesDir.path));
    expect(files(), ['20261204-120000-0a1b2.txt']);

    final id = store.create(color: NoteColor.green).id;
    store
      ..setText(id, '# New')
      ..setFrame(id, size: const Size(400, 250));
    await store.flush();
    expect(files(), ['20261204-120000-0a1b2.txt', 'New.md']);
    expect(await root.list().map((e) => e.uri.pathSegments.where((s) => s.isNotEmpty).last).toList(), ['Notes']);
    expect(withText(await open(), '# New').color, NoteColor.green, reason: 'its colour is the folder\'s');
  });

  test('a title a file name cannot hold is made into one', () async {
    final store = await open();
    store.setText(store.create().id, '# a/b: c? [[d]] #e');
    store.setText(store.create().id, '# ...');
    await store.flush();
    expect(files(), [matches(untitledFile), 'ab c d e.md'], reason: 'a title with nothing a name can hold is no title');
  });

  test('an empty note leaves nothing on disk, and emptying one removes it', () async {
    final store = await open();
    store.create();
    final written = store.create().id;
    store.setText(written, '# something');
    await store.flush();
    expect(files(), ['something.md']);

    store.setText(written, '   ');
    await store.flush();
    expect(files(), isEmpty);
  });

  test('a broken layout file costs colour, not notes', () async {
    await notesDir.create(recursive: true);
    await File('${notesDir.path}/abc.md').writeAsString('kept');
    await layoutFile.parent.create(recursive: true);
    await layoutFile.writeAsString('{not json');

    final note = withText(await open(), 'kept');
    expect(note.color, NoteColor.yellow);
  });

  test('delete removes the file', () async {
    final store = await open();
    final id = store.create().id;
    store.setText(id, 'gone soon');
    await store.flush();
    await store.delete(id);
    expect(files(), isEmpty);
    expect(store[id], isNull);
  });

  group('a note\'s color is its tile\'s in Files', () {
    FolderLayoutFile folderLayout() => FolderLayoutFile(const LocalFileSystem(), notesDir.path);

    test('kept in the folder\'s layout, the default as none', () async {
      final store = await open();
      final blue = store.create().id;
      final plain = store.create().id;
      store
        ..setText(blue, '# Blue')
        ..setColor(blue, NoteColor.blue)
        ..setText(plain, '# Plain');
      await store.flush();
      expect((await folderLayout().read()).swatches, {'Blue.md': KSwatchName.sky});
      expect(await layoutFile.readAsString(), isNot(contains('color')), reason: 'not kept with the windows');
    });

    test('a color chosen before the note has a file is kept once it has one', () async {
      final store = await open();
      final id = store.create(color: NoteColor.pink).id;
      await store.flush();
      store.setText(id, '# Pink');
      await store.flush();
      expect((await folderLayout().read()).swatches, {'Pink.md': KSwatchName.rose});
    });

    test('it goes with a rename, and is forgotten with the note', () async {
      final store = await open();
      final id = store.create().id;
      store
        ..setText(id, '# G')
        ..setColor(id, NoteColor.green);
      await store.flush();
      store.setText(id, '# Groceries');
      await store.flush();
      expect((await folderLayout().read()).swatches, {'Groceries.md': KSwatchName.sage});
      await store.delete(id);
      expect((await folderLayout().read()).swatches, isEmpty);
    });

    test('the color Files chose is the note\'s', () async {
      await notesDir.create(recursive: true);
      await File('${notesDir.path}/Mine.md').writeAsString('# Mine');
      await folderLayout().update((layout) => layout.recoloured('Mine.md', KSwatchName.graphite));
      expect(withText(await open(), '# Mine').color, NoteColor.charcoal);
    });

    test('one kept with the windows by an earlier version is moved to the folder, once', () async {
      await notesDir.create(recursive: true);
      await File('${notesDir.path}/Old.md').writeAsString('# Old');
      await layoutFile.parent.create(recursive: true);
      await layoutFile.writeAsString('{"notes": {"Old.md": {"color": "purple", "open": true}}}');
      expect(withText(await open(), '# Old').color, NoteColor.purple);
      expect((await folderLayout().read()).swatches, {'Old.md': KSwatchName.lilac});
      expect(await layoutFile.readAsString(), isNot(contains('color')));

      // Set back to the default in Files, it stays so.
      await folderLayout().update((layout) => layout.recoloured('Old.md', null));
      expect(withText(await open(), '# Old').color, NoteColor.yellow);
    });
  });

  group('watching the folder', () {
    /// Waits until [condition] holds, which the folder's events eventually make
    /// true.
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
      await notesDir.create(recursive: true);
      await File('${notesDir.path}/before.md').writeAsString('before');
      final store = await watching();
      final id = withText(store, 'before').id;
      await File('${notesDir.path}/before.md').writeAsString('after');
      await eventually(() => store[id]!.text == 'after');
    });

    test('a file added becomes a note; a file deleted takes its note away', () async {
      final store = await watching();
      final file = File('${notesDir.path}/From elsewhere.md');
      await file.writeAsString('synced in');
      await eventually(() => store.notes.any((n) => n.text == 'synced in'));
      await file.delete();
      await eventually(() => store.notes.isEmpty);
    });

    test('a color chosen in Files shows up', () async {
      await notesDir.create(recursive: true);
      await File('${notesDir.path}/Mine.md').writeAsString('# Mine');
      final store = await watching();
      final id = withText(store, '# Mine').id;
      await FolderLayoutFile(
        const LocalFileSystem(),
        notesDir.path,
      ).update((layout) => layout.recoloured('Mine.md', KSwatchName.sky));
      await eventually(() => store[id]!.color == NoteColor.blue);
    });

    test('a note renamed elsewhere stays the same note', () async {
      final store = await watching();
      final id = store.create().id;
      store.setText(id, '# Groceries');
      await store.flush();
      await File('${notesDir.path}/Groceries.md').rename('${notesDir.path}/Shopping.md');
      await eventually(() => store.pathOf(id) == '${notesDir.path}/Shopping.md');
      expect(store[id]!.text, '# Groceries');
    });

    test('typing not yet written wins over the disk, and is written over it', () async {
      final store = await watching();
      final id = store.create().id;
      store.setText(id, '# typed');
      await store.flush();

      store.setText(id, '# typed\nmore');
      await File('${notesDir.path}/typed.md').writeAsString('changed elsewhere');
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(store[id]!.text, '# typed\nmore');
      await eventually(() => File('${notesDir.path}/typed.md').readAsStringSync() == '# typed\nmore');
    });

    test('its own writes and renames change nothing', () async {
      final store = await watching();
      final id = store.create().id;
      store.setText(id, '# mine');
      await store.flush();
      store.setText(id, '# still mine');
      var changes = 0;
      store.addListener(() => changes++);
      await store.flush();
      await Future<void>.delayed(const Duration(milliseconds: 800));
      expect(
        changes,
        1,
        reason: 'its rename, which a host following its file is told of; the echoes of its writes nothing',
      );
      expect(store.notes.single.text, '# still mine');
      expect(files(), ['still mine.md']);
    });
  });
}
