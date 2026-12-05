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

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_mobile_app_test');
    store = await NoteStore.open(
      NoteFiles(fs: const LocalFileSystem(), folder: '${root.path}/Notes', layoutPath: '${root.path}/state/notes.json'),
    );
    folders = [];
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
    );
    addTearDown(app.dispose);
    return app;
  }

  test('starts on the list, with no note open', () {
    final app = start();
    expect(app.note, isNull);
    expect(app.settingsPage, isNull);
  });

  test('a new note opens ready to type in, in the colour for new notes', () {
    final app = start(settings: SettingsStore.memory(const Settings(defaultColor: NoteColor.green)));
    app.newNote();
    expect(app.note!.autofocus, isTrue);
    expect(app.note!.note!.color, NoteColor.green);
    expect(app.note!.isActive, isTrue, reason: 'no hover on a phone, so its commands always show');
  });

  test('opening a note from the list shows it; opening another replaces it', () {
    final first = store.create().id;
    final second = store.create().id;
    store
      ..setText(first, 'first')
      ..setText(second, 'second');
    final app = start()..openNote(first);
    expect(app.note!.id, first);
    expect(app.note!.autofocus, isFalse);
    app.openNote(second);
    expect(app.note!.id, second);
    expect(store[first]!.open, isFalse);
  });

  test('going back from an empty note forgets it; a written one is kept', () {
    final app = start()..newNote();
    final blank = app.note!.id;
    app.closeNote();
    expect(store[blank], isNull);
    expect(app.note, isNull);

    app.newNote();
    final written = app.note!.id;
    store.setText(written, 'keep me');
    app.closeNote();
    expect(store[written]!.text, 'keep me');
    expect(store[written]!.open, isFalse);
  });

  test('deleting the open note goes back to the list', () async {
    final app = start()..newNote();
    final id = app.note!.id;
    store.setText(id, 'doomed');
    await app.deleteNote(id);
    expect(app.note, isNull);
    expect(store[id], isNull);
  });

  test('a note deleted outside the app closes its page', () async {
    final id = store.create().id;
    store.setText(id, 'synced away');
    await store.flush();
    store.watchFolder();
    final app = start()..openNote(id);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await File(store.pathOf(id)!).delete();
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (app.note != null && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(app.note, isNull);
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
