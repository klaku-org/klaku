import 'dart:async';
import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/data/services/settings_file.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/domain/settings.dart';
import 'package:klaku_notes/src/ui/app/app_view_model.dart';
import 'package:klaku_window/klaku_window.dart';

class _Window extends ChangeNotifier implements PlatformWindow {
  _Window(this.onCloseRequested, this.title, this.contentSize);

  final VoidCallback onCloseRequested;
  String title;
  @override
  Size contentSize;
  @override
  Offset? position;
  int activations = 0;
  bool destroyed = false;

  @override
  bool get isActive => false;
  @override
  void activate() => activations++;
  @override
  void destroy() => destroyed = true;
  @override
  void setTitle(String title) => this.title = title;
  @override
  void moveTo(Offset position) => this.position = position;
  @override
  void beginMove() {}
  @override
  void beginResize(WindowEdge edge) {}

  /// Simulates the window manager's close: Alt+F4, or the dock.
  void closeFromWindowManager() => onCloseRequested();

  /// Simulates the window manager reporting where the window went.
  void frameChanged(Size size, Offset position) {
    contentSize = size;
    this.position = position;
    notifyListeners();
  }
}

class _Platform implements WindowPlatform {
  final lists = <_Window>[];
  final notes = <_Window>[];
  final settings = <_Window>[];

  @override
  bool get frameless => true;

  @override
  PlatformWindow createWindow({
    required WindowRole role,
    required Size size,
    required String title,
    required VoidCallback onCloseRequested,
  }) {
    final window = _Window(onCloseRequested, title, size);
    switch (role) {
      case WindowRole.main:
        lists.add(window);
      case WindowRole.utility:
        settings.add(window);
      case WindowRole.document:
        notes.add(window);
    }
    return window;
  }

  @override
  Widget present(List<PresentedWindow> windows) => const SizedBox();
}

void main() {
  late Directory root;
  late NoteFiles files;
  late _Platform platform;
  late Completer<void> quit;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_notes_app_test');
    files = NoteFiles(
      fs: const LocalFileSystem(),
      folder: '${root.path}/Notes',
      layoutPath: '${root.path}/state/notes.json',
    );
    platform = _Platform();
    quit = Completer();
  });
  tearDown(() => root.delete(recursive: true));

  Future<(NotesAppViewModel, NoteStore)> start() async {
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete())..start();
    return (app, store);
  }

  /// Writes notes to disk as if from an earlier run; [open] notes had windows
  /// when it ended.
  Future<void> seed({required List<String> open, List<String> closed = const []}) async {
    final store = await NoteStore.open(files);
    for (final text in [...open, ...closed]) {
      final id = store.create().id;
      store
        ..setText(id, text)
        ..setOpen(id, open: open.contains(text));
    }
    await store.flush();
  }

  test('starting reopens the notes left open, and the list', () async {
    await seed(open: ['left open'], closed: ['put away']);
    final (app, _) = await start();
    expect(app.list, isNotNull);
    expect([for (final w in app.notes) w.viewModel.note!.text], ['left open']);
    expect(platform.notes.single.title, 'left open');
  });

  test('opening a note that is already open raises its window', () async {
    await seed(open: ['once']);
    final (app, _) = await start();
    app.openNote(app.notes.single.viewModel.id);
    expect(platform.notes, hasLength(1));
    expect(platform.notes.single.activations, 1);
  });

  test('a new note opens ready to type in; reopened ones do not', () async {
    await seed(open: ['old']);
    final (app, _) = await start();
    app.newNote();
    expect([for (final w in app.notes) w.viewModel.autofocus], [false, true]);
  });

  test('closing an empty note forgets it; a written one is only put away', () async {
    final (app, store) = await start();
    app
      ..newNote()
      ..newNote();
    final [blank, written] = [for (final w in app.notes) w.viewModel.id];
    store.setText(written, 'keep me');

    platform.notes[0].closeFromWindowManager();
    app.closeNote(written);

    expect(store[blank], isNull);
    expect(store[written]!.open, isFalse);
    expect(app.notes, isEmpty);
    expect(platform.notes.every((w) => w.destroyed), isTrue);
  });

  test('the app writes everything and quits once its last window closes', () async {
    final (app, store) = await start();
    app.newNote();
    final id = app.notes.single.viewModel.id;
    store.setText(id, '# last words');

    app.closeList();
    await pumpEventQueue();
    expect(quit.isCompleted, isFalse, reason: 'a note is still open');
    app.closeNote(id);
    await quit.future.timeout(const Duration(seconds: 5));

    expect(store.hasPendingWrites, isFalse);
    expect(await File('${files.folder}/last words.md').readAsString(), '# last words');
  });

  test('a note remembers where its window was moved and resized to', () async {
    final (app, store) = await start();
    app.newNote();
    final id = app.notes.single.viewModel.id;
    platform.notes.single.frameChanged(const Size(400, 300), const Offset(50, 60));
    expect(store[id]!.size, const Size(400, 300));
    expect(store[id]!.position, const Offset(50, 60));
  });

  test('deleting an open note closes its window', () async {
    final (app, store) = await start();
    app.newNote();
    final id = app.notes.single.viewModel.id;
    store.setText(id, 'doomed');
    await app.deleteNote(id);
    expect(store[id], isNull);
    expect(app.notes, isEmpty);
    expect(platform.notes.single.destroyed, isTrue);
  });

  test('a later launch asking for a new note gets one; any other raises the list', () async {
    final (app, _) = await start();
    await app.handle('new');
    expect(app.notes, hasLength(1));
    expect(app.notes.single.viewModel.autofocus, isTrue);
    await app.handle('show');
    expect(platform.lists, hasLength(1));
    expect(platform.lists.single.activations, 1);
  });

  test('launched for a new note, the app opens one without the list', () async {
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete())
      ..start(const ['new']);
    expect(app.notes, hasLength(1));
    expect(app.list, isNull);
  });

  test('a note deleted outside the app closes its window', () async {
    await seed(open: ['doomed']);
    final (app, store) = await start();
    store.watchFolder();
    addTearDown(store.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final id = app.notes.single.viewModel.id;
    await File(store.pathOf(id)!).delete();
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (app.notes.isNotEmpty && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(app.notes, isEmpty);
    expect(platform.notes.single.destroyed, isTrue);
  });

  test('changing the notes folder keeps the choice, writes everything and starts again', () async {
    final file = SettingsFile(const LocalFileSystem().file('${root.path}/config/settings.json'));
    final settings = await SettingsStore.open(file);
    final relaunched = Completer<void>();
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(
      store: store,
      platform: platform,
      quit: () async => quit.complete(),
      settings: settings,
      relaunch: () async => relaunched.complete(),
    )..start();
    app.newNote();
    store.setText(app.notes.single.viewModel.id, 'unsaved');

    final elsewhere = Directory('${root.path}/Elsewhere');
    await app.changeNotesFolder(elsewhere.path);
    expect(relaunched.isCompleted, isTrue);
    expect(elsewhere.existsSync(), isTrue);
    expect((await file.read()).notesDir, elsewhere.absolute.path);
    expect(store.hasPendingWrites, isFalse);
  });

  test('choosing the folder already in use changes nothing', () async {
    final file = SettingsFile(const LocalFileSystem().file('${root.path}/config/settings.json'));
    final settings = await SettingsStore.open(file);
    var relaunched = false;
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(
      store: store,
      platform: platform,
      quit: () async {},
      settings: settings,
      relaunch: () async => relaunched = true,
    );
    await app.changeNotesFolder(files.folder);
    expect(relaunched, isFalse);
    expect(file.file.existsSync(), isFalse);
  });

  group('opening a note by its file', () {
    test('opens the note in that file', () async {
      await seed(open: [], closed: ['# Groceries\nmilk']);
      final (app, _) = await start();
      await app.handle('open ${files.folder}/Groceries.md');
      expect([for (final w in app.notes) w.viewModel.note!.text], ['# Groceries\nmilk']);
    });

    test('reads a file made since the app last looked', () async {
      final (app, _) = await start();
      await File('${files.folder}/Just now.md').create(recursive: true);
      await File('${files.folder}/Just now.md').writeAsString('Just now');
      await app.handle('open ${files.folder}/Just now.md');
      expect([for (final w in app.notes) w.viewModel.note!.text], ['Just now']);
    });

    test('a file that is not a note brings up the list instead', () async {
      final (app, _) = await start();
      final picture = File('${root.path}/Desktop/photo.jpg')
        ..createSync(recursive: true)
        ..writeAsStringSync('not a note');
      await app.handle('open ${picture.path}');
      expect(app.notes, isEmpty);
      expect(platform.lists.single.activations, 1);
    });

    test('a note in another folder opens there, and its folder is let go with its window', () async {
      final store = await NoteStore.open(files);
      final app = NotesAppViewModel(
        store: store,
        platform: platform,
        quit: () async => quit.complete(),
        folderOf: (path) => NoteFiles(fs: const LocalFileSystem(), folder: File(path).parent.path),
      )..start();
      final groceries = File('${root.path}/Desktop/Groceries.md')
        ..createSync(recursive: true)
        ..writeAsStringSync('# Groceries\nmilk');
      await app.handle('open ${groceries.path}');
      final note = app.notes.single.viewModel;
      expect(note.note!.text, '# Groceries\nmilk');

      note.setText('# Groceries\nmilk, eggs');
      app.closeNote(note.id);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(groceries.readAsStringSync(), '# Groceries\nmilk, eggs');
      expect(
        Directory(files.folder).existsSync() ? Directory(files.folder).listSync() : const <FileSystemEntity>[],
        isEmpty,
      );
    });

    test('launched with files, the app opens them without the list', () async {
      await seed(open: [], closed: ['# One', '# Two']);
      final store = await NoteStore.open(files);
      final app = NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete())
        ..start(['open ${files.folder}/One.md', 'open ${files.folder}/Two.md']);
      await pumpEventQueue();
      expect([for (final w in app.notes) w.viewModel.note!.text], ['# One', '# Two']);
      expect(app.list, isNull);
    });
  });

  test('a new note starts in the colour the settings give new notes', () async {
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(
      store: store,
      platform: platform,
      quit: () async {},
      settings: SettingsStore.memory(const Settings(defaultColor: NoteColor.green)),
    )..newNote();
    expect(app.notes.single.viewModel.note!.color, NoteColor.green);
  });

  test('the settings window opens once, and keeps the app open', () async {
    final (app, _) = await start();
    app
      ..showSettings()
      ..showSettings();
    expect(platform.settings, hasLength(1));
    expect(platform.settings.single.activations, 1);

    app.closeList();
    await pumpEventQueue();
    expect(quit.isCompleted, isFalse, reason: 'the settings are still open');
    app.closeSettings();
    await quit.future.timeout(const Duration(seconds: 5));
  });

  test('launched at login, the app reopens what was open and nothing more', () async {
    await seed(open: ['left open']);
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete())..start(const []);
    expect(app.notes, hasLength(1));
    expect(app.list, isNull);
  });

  test('launched at login with nothing left open, the app quietly ends', () async {
    final store = await NoteStore.open(files);
    NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete()).start(const []);
    await quit.future.timeout(const Duration(seconds: 5));
    expect(platform.lists, isEmpty);
  });
}
