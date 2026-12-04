// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:async';
import 'dart:io';

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/note_store.dart';
import 'package:klaku_notes/src/data/services/note_files.dart';
import 'package:klaku_notes/src/data/services/window_platform.dart';
import 'package:klaku_notes/src/domain/note_edge.dart';
import 'package:klaku_notes/src/ui/app/app_view_model.dart';

class _Window extends ChangeNotifier implements RegularWindowController {
  _Window(this.delegate, this.title, this.contentSize);

  final RegularWindowControllerDelegate delegate;
  @override
  String title;
  @override
  Size contentSize;
  Offset? position;
  int activations = 0;
  bool destroyed = false;

  @override
  bool get isActivated => false;
  @override
  void activate() => activations++;
  @override
  void destroy() => destroyed = true;
  @override
  void setTitle(String title) => this.title = title;

  /// Alt+F4, or the dock's close.
  void closeFromWindowManager() => delegate.onWindowCloseRequested(this);

  /// The window manager reporting where the window went.
  void frameChanged(Size size, Offset position) {
    contentSize = size;
    this.position = position;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Platform implements WindowPlatform {
  final lists = <_Window>[];
  final notes = <_Window>[];

  @override
  bool get canPlace => true;
  @override
  bool get frameless => true;

  @override
  RegularWindowController createListWindow({
    required Size size,
    required String title,
    required RegularWindowControllerDelegate delegate,
  }) {
    final window = _Window(delegate, title, size);
    lists.add(window);
    return window;
  }

  @override
  RegularWindowController createNoteWindow({
    required Size size,
    required String title,
    required RegularWindowControllerDelegate delegate,
  }) {
    final window = _Window(delegate, title, size);
    notes.add(window);
    return window;
  }

  @override
  void beginMove(RegularWindowController window) {}
  @override
  void beginResize(RegularWindowController window, NoteEdge edge) {}
  @override
  Offset? positionOf(RegularWindowController window) => (window as _Window).position;
  @override
  void moveTo(RegularWindowController window, Offset position) => (window as _Window).position = position;
}

void main() {
  late Directory root;
  late NoteFiles files;
  late _Platform platform;
  late Completer<void> quit;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_notes_app_test');
    files = NoteFiles(notesDir: Directory('${root.path}/Notes'), layoutFile: File('${root.path}/state/notes.json'));
    platform = _Platform();
    quit = Completer();
  });
  tearDown(() => root.delete(recursive: true));

  Future<(NotesAppViewModel, NoteStore)> start() async {
    final store = await NoteStore.open(files);
    final app = NotesAppViewModel(store: store, platform: platform, quit: () async => quit.complete())..start();
    return (app, store);
  }

  /// Notes on disk from an earlier run: [open] ones had windows when it ended.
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
    store.setText(id, 'last words');

    app.closeList();
    await pumpEventQueue();
    expect(quit.isCompleted, isFalse, reason: 'a note is still open');
    app.closeNote(id);
    await quit.future.timeout(const Duration(seconds: 5));

    expect(store.hasPendingWrites, isFalse);
    expect(await File('${files.notesDir.path}/$id.txt').readAsString(), 'last words');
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
}
