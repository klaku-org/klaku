import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/domain/settings.dart';
import 'package:klaku_notes/src/ui/mobile/mobile_app_view_model.dart';

void main() {
  late Directory root;
  late NoteStore store;
  late List<String> folders;
  late int left;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_mobile_app_test');
    store = await NoteStore.open(
      NoteFiles(fs: const LocalFileSystem(), folder: '${root.path}/Notes', layoutPath: '${root.path}/state/notes.json'),
    );
    folders = [];
    left = 0;
  });
  tearDown(() async {
    store.dispose();
    await root.delete(recursive: true);
  });

  MobileAppViewModel start({SettingsStore? settings}) {
    final app = MobileAppViewModel(
      store: store,
      settings: settings ?? SettingsStore.memory(),
      changeNotesFolder: (dir) async => folders.add(dir),
      leave: () => left++,
    );
    addTearDown(app.dispose);
    return app;
  }

  test('starts on a new note, ready to type in, in the colour for new notes', () {
    final app = start(settings: SettingsStore.memory(const Settings(defaultColor: NoteColor.green)));
    expect(app.note!.autofocus, isTrue);
    expect(app.note!.note!.color, NoteColor.green);
    expect(app.note!.isActive, isTrue, reason: 'no hover on a phone, so its commands always show');
    expect(app.settingsPage, isNull);
  });

  test('a new note takes the place of the one open, which is kept if it has words', () {
    final app = start();
    final first = app.note!.id;
    store.setText(first, 'first');
    app.newNote();
    expect(app.note!.id, isNot(first));
    expect(store[first]!.text, 'first');
    expect(store[first]!.open, isFalse);
    expect(left, 0);
  });

  test('closing an empty note forgets it, and leaves; a written one is kept', () {
    final app = start();
    final blank = app.note!.id;
    app.closeNote();
    expect(store[blank], isNull);
    expect(app.note, isNull);
    expect(left, 1);

    app.newNote();
    final written = app.note!.id;
    store.setText(written, 'keep me');
    app.closeNote();
    expect(store[written]!.text, 'keep me');
    expect(left, 2);
  });

  test('deleting the open note leaves', () async {
    final app = start();
    final id = app.note!.id;
    store.setText(id, 'doomed');
    await app.deleteNote(id);
    expect(app.note, isNull);
    expect(store[id], isNull);
    expect(left, 1);
  });

  test('the note deleted outside the app, it leaves', () async {
    final app = start();
    final id = app.note!.id;
    store.setText(id, 'synced away');
    await store.flush();
    store.watchFolder();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await File(store.pathOf(id)!).delete();
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (app.note != null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(app.note, isNull);
    expect(left, 1);
  });

  test('the settings open once, without starting at login, and change the folder through the app', () async {
    final app = start()..showSettings();
    final page = app.settingsPage!;
    app.showSettings();
    expect(app.settingsPage, same(page));
    expect(page.canStartAtLogin, isFalse);
    expect(page.notesFolder, '${root.path}/Notes');

    await page.changeNotesFolder('/sdcard/Elsewhere');
    expect(folders, ['/sdcard/Elsewhere']);

    app.closeSettings();
    expect(app.settingsPage, isNull);
  });
}
