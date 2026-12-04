import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../services/note_files.dart';
import 'note_book.dart';

/// Every desktop note, kept in [NoteFiles].
///
/// The words are the note. Its colour, size, position and whether it was open
/// are layout, kept apart; that file is a cache: missing, unreadable or stale,
/// it costs notes their colour and place, and nothing more.
///
/// A note with no words is never written. Creating one and closing it again
/// leaves nothing behind.
class NoteStore extends NoteBook {
  NoteStore._(this._files);

  final NoteFiles _files;
  final Map<String, Note> _notes = {};
  final Map<String, Timer> _pendingText = {};
  Timer? _pendingLayout;
  StreamSubscription<String>? _watch;
  final Map<String, Timer> _pendingReads = {};

  static const _settle = Duration(milliseconds: 300);

  static Future<NoteStore> open(NoteFiles files) async {
    final store = NoteStore._(files);
    await store._load();
    return store;
  }

  /// The folder the notes are in.
  Directory get folder => _files.notesDir;

  /// Newest first, the order the list shows them in.
  List<Note> get notes => _notes.values.toList()..sort((a, b) => b.modified.compareTo(a.modified));

  @override
  Note? operator [](String id) => _notes[id];

  Future<void> _load() async {
    for (final (:id, :text, :modified) in await _files.readTexts()) {
      _notes[id] = Note(id: id, text: text, modified: modified);
    }
    for (final MapEntry(:key, :value) in (await _files.readLayouts()).entries) {
      final note = _notes[key];
      if (note != null && value is Map<String, Object?>) _notes[key] = _withLayout(note, value);
    }
  }

  /// Keeps up with the folder: a note edited, added or deleted by anything
  /// else (an editor, a sync tool) changes here too. Typing not yet written
  /// wins over the disk, and is written over it once it settles.
  void watchFolder() {
    _watch ??= _files.watchTexts().listen(
      (id) {
        // One save is several events (a temporary file, a rename); read once
        // they are over.
        _pendingReads[id]?.cancel();
        _pendingReads[id] = Timer(_settle, () => _reread(id));
      },
      // Without a watch the app still works; outside edits wait for a restart.
      onError: (Object _) {},
    );
  }

  Future<void> _reread(String id) async {
    _pendingReads.remove(id);
    final onDisk = await _files.readText(id);
    if (_pendingText.containsKey(id)) return;
    final note = _notes[id];
    if (onDisk == null) {
      // Gone from disk. A note with no words was never there to begin with.
      if (note == null || note.isEmpty) return;
      _notes.remove(id);
      _scheduleLayout();
    } else if (note == null) {
      _notes[id] = Note(id: id, text: onDisk.text, modified: onDisk.modified);
    } else if (note.text != onDisk.text) {
      _notes[id] = note.copyWith(text: onDisk.text, modified: onDisk.modified);
    } else {
      return;
    }
    notifyListeners();
  }

  /// A new, empty note. It exists in memory until it has words.
  Note create({NoteColor? color}) {
    final note = Note(id: newNoteId(), color: color ?? NoteColor.yellow, open: true);
    _notes[note.id] = note;
    _scheduleLayout();
    notifyListeners();
    return note;
  }

  @override
  void setText(String id, String text) {
    final note = _notes[id];
    if (note == null || note.text == text) return;
    _notes[id] = note.copyWith(text: text, modified: DateTime.now());
    _pendingText[id]?.cancel();
    _pendingText[id] = Timer(_settle, () => _writeText(id));
    notifyListeners();
  }

  @override
  void setColor(String id, NoteColor color) {
    final note = _notes[id];
    if (note == null || note.color == color) return;
    _notes[id] = note.copyWith(color: color);
    _scheduleLayout();
    notifyListeners();
  }

  void setOpen(String id, {required bool open}) {
    final note = _notes[id];
    if (note == null || note.open == open) return;
    _notes[id] = note.copyWith(open: open);
    _scheduleLayout();
    notifyListeners();
  }

  /// Where a window ended up. Not announced: nothing draws a note's frame
  /// except the window manager, so nobody has to rebuild for it.
  void setFrame(String id, {required Size size, Offset? position}) {
    final note = _notes[id];
    if (note == null) return;
    if (note.size == size && (position == null || note.position == position)) return;
    _notes[id] = note.copyWith(size: size, position: position);
    _scheduleLayout();
  }

  Future<void> delete(String id) async {
    if (_notes.remove(id) == null) return;
    _pendingText.remove(id)?.cancel();
    notifyListeners();
    await _files.deleteText(id);
    _scheduleLayout();
  }

  /// Writes everything still waiting to be written. Called before the app
  /// exits, since a timer that has not fired by then never will.
  Future<void> flush() async {
    final ids = _pendingText.keys.toList();
    for (final id in ids) {
      _pendingText.remove(id)?.cancel();
      await _writeText(id);
    }
    if (_pendingLayout != null) {
      _pendingLayout!.cancel();
      _pendingLayout = null;
      await _writeLayout();
    }
  }

  Future<void> _writeText(String id) async {
    _pendingText.remove(id);
    final note = _notes[id];
    if (note == null) return;
    // A note emptied out is a note that is not there, on disk as in the list.
    if (note.isEmpty) return _files.deleteText(id);
    await _files.writeText(id, note.text);
  }

  void _scheduleLayout() {
    _pendingLayout?.cancel();
    _pendingLayout = Timer(_settle, () {
      _pendingLayout = null;
      _writeLayout();
    });
  }

  Future<void> _writeLayout() => _files.writeLayouts({
        for (final note in _notes.values)
          if (!note.isEmpty) note.id: _layoutOf(note),
      });

  static Map<String, Object?> _layoutOf(Note note) => {
        'color': note.color.name,
        'open': note.open,
        'width': note.size.width,
        'height': note.size.height,
        if (note.position case final position?) ...{'x': position.dx, 'y': position.dy},
      };

  /// [note] with a saved layout applied. Anything missing or malformed keeps
  /// the default.
  static Note _withLayout(Note note, Map<String, Object?> json) {
    final w = json['width'], h = json['height'];
    final x = json['x'], y = json['y'];
    return Note(
      id: note.id,
      text: note.text,
      modified: note.modified,
      color: NoteColor.parse(json['color']),
      open: json['open'] == true,
      size: (w is num && h is num && w > 0 && h > 0) ? Size(w.toDouble(), h.toDouble()) : Note.defaultSize,
      position: (x is num && y is num) ? Offset(x.toDouble(), y.toDouble()) : null,
    );
  }

  @override
  void dispose() {
    _watch?.cancel();
    for (final timer in [..._pendingText.values, ..._pendingReads.values]) {
      timer.cancel();
    }
    _pendingLayout?.cancel();
    super.dispose();
  }

  @visibleForTesting
  bool get hasPendingWrites => _pendingText.isNotEmpty || _pendingLayout != null;
}
