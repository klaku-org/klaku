// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/_window.dart';

import 'note.dart';
import 'note_page.dart';
import 'note_store.dart';
import 'notes_list.dart';
import 'window_platform.dart';

/// The app: one process, a list of every note, and a window per open note.
///
/// A note that is already open is raised rather than opened twice, because
/// two windows onto one note is how a sentence gets lost. Closing the list
/// leaves the notes where they are; the app ends when its last window does.
class StickyNotesApp extends StatefulWidget {
  const StickyNotesApp({required this.store, required this.platform, super.key});

  final NoteStore store;
  final WindowPlatform platform;

  @override
  State<StickyNotesApp> createState() => _StickyNotesAppState();
}

class _StickyNotesAppState extends State<StickyNotesApp> {
  NoteStore get _store => widget.store;
  WindowPlatform get _platform => widget.platform;

  RegularWindowController? _list;
  final Map<String, RegularWindowController> _noteWindows = {};
  final Set<String> _justCreated = {};

  @override
  void initState() {
    super.initState();
    for (final note in _store.notes.reversed) {
      if (note.open) _openWindow(note);
    }
    // The list comes up at launch, the way the app is found again.
    _showList();
  }

  void _showList() {
    final list = _list;
    if (list != null) {
      list.activate();
      return;
    }
    setState(() {
      _list = RegularWindowController(
        size: const Size(360, 520),
        title: 'Sticky Notes',
        delegate: _CloseHandler(_closeList),
      );
    });
  }

  void _closeList() {
    final list = _list;
    if (list == null) return;
    setState(() => _list = null);
    list.destroy();
    _quitIfDone();
  }

  void _newNote() {
    final note = _store.create();
    _justCreated.add(note.id);
    _openWindow(note);
  }

  void _openNote(String id) {
    final note = _store[id];
    if (note == null) return;
    _openWindow(note);
  }

  void _openWindow(Note note) {
    final existing = _noteWindows[note.id];
    if (existing != null) {
      existing.activate();
      return;
    }
    final window = _platform.createNoteWindow(
      size: note.size,
      title: note.title,
      delegate: _CloseHandler(() => _closeNote(note.id)),
    );
    if (note.position case final position?) _platform.moveTo(window, position);
    window.addListener(() => _remember(note.id, window));
    _store.setOpen(note.id, open: true);
    setState(() => _noteWindows[note.id] = window);
  }

  /// Keeps the note's size and place as the window manager reports them.
  void _remember(String id, RegularWindowController window) {
    if (!_noteWindows.containsKey(id)) return;
    _store.setFrame(id, size: window.contentSize, position: _platform.positionOf(window));
  }

  /// Puts the note away. An empty note is not kept: closing it is the same
  /// as never having written it.
  void _closeNote(String id) {
    final window = _noteWindows.remove(id);
    _justCreated.remove(id);
    if (window == null) return;
    setState(() {});
    window.destroy();
    if (_store[id]?.isEmpty ?? false) {
      _store.delete(id);
    } else {
      _store.setOpen(id, open: false);
    }
    _quitIfDone();
  }

  Future<void> _deleteNote(String id) async {
    final window = _noteWindows.remove(id);
    _justCreated.remove(id);
    if (window != null) {
      setState(() {});
      window.destroy();
    }
    await _store.delete(id);
    _quitIfDone();
  }

  Future<void> _quitIfDone() async {
    if (_list != null || _noteWindows.isNotEmpty) return;
    await _store.flush();
    exit(0);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return ViewCollection(
      views: [
        if (list != null)
          RegularWindow(
            key: const ValueKey('list'),
            controller: list,
            child: _themed(
              NotesList(
                store: _store,
                onNew: _newNote,
                onOpen: _openNote,
                onDelete: _deleteNote,
              ),
            ),
          ),
        for (final MapEntry(key: id, value: window) in _noteWindows.entries)
          RegularWindow(
            key: ValueKey(id),
            controller: window,
            child: _themed(
              NotePage(
                store: _store,
                id: id,
                window: window,
                platform: _platform,
                autofocus: _justCreated.contains(id),
                onNew: _newNote,
                onClose: () => _closeNote(id),
                onDelete: () => _deleteNote(id),
                onShowList: _showList,
              ),
            ),
          ),
      ],
    );
  }

  Widget _themed(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Sticky Notes',
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF7A6400),
          visualDensity: VisualDensity.compact,
        ),
        home: home,
      );
}

/// Routes the window manager's close (Alt+F4, the dock) through the same path
/// as the note's own close button.
class _CloseHandler with RegularWindowControllerDelegate {
  _CloseHandler(this.onClose);

  final VoidCallback onClose;

  @override
  void onWindowCloseRequested(RegularWindowController controller) => onClose();
}
