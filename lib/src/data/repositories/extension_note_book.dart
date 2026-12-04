import 'dart:async';

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../services/extension_storage.dart';
import 'note_book.dart';

/// The notes stuck on web pages, as the browser extension keeps them.
///
/// This side owns a note's words and colour; where it sits on its page is the
/// content script's, in a record of its own.
class ExtensionNoteBook extends NoteBook {
  ExtensionNoteBook(this._storage);

  final ExtensionStorage _storage;
  final Map<String, Note> _notes = {};
  final Map<String, Future<Note>> _loading = {};
  final Map<String, Timer> _pending = {};

  static const _settle = Duration(milliseconds: 300);

  @override
  Note? operator [](String id) => _notes[id];

  /// The note [id], fetched the first time a frame on any page shows it.
  Future<Note> load(String id) {
    if (_notes[id] case final note?) return Future.value(note);
    // A block body: `remove` returns this very future, and whenComplete would
    // wait on whatever its callback returns.
    return _loading[id] ??= _read(id).whenComplete(() {
      _loading.remove(id);
    });
  }

  Future<Note> _read(String id) async {
    final (:text, :color) = await _storage.read(id);
    return _notes[id] = Note(id: id, text: text, color: NoteColor.parse(color), open: true);
  }

  @override
  void setText(String id, String text) {
    final note = _notes[id];
    if (note == null || note.text == text) return;
    _notes[id] = note.copyWith(text: text, modified: DateTime.now());
    _schedule(id);
    notifyListeners();
  }

  @override
  void setColor(String id, NoteColor color) {
    final note = _notes[id];
    if (note == null || note.color == color) return;
    _notes[id] = note.copyWith(color: color);
    _schedule(id);
    notifyListeners();
  }

  void _schedule(String id) {
    _pending[id]?.cancel();
    _pending[id] = Timer(_settle, () => _write(id));
  }

  Future<void> _write(String id) async {
    _pending.remove(id);
    final note = _notes[id];
    if (note == null) return;
    await _storage.write(id, text: note.text, color: note.color.name);
  }

  /// Takes the note off its page and out of storage.
  Future<void> delete(String id) async {
    _pending.remove(id)?.cancel();
    _notes.remove(id);
    notifyListeners();
    await _storage.delete(id);
  }

  /// A new note on the same page, just below and to the right of [id].
  Future<void> addBeside(String id) => _storage.spawnBeside(id);

  @override
  void dispose() {
    for (final timer in _pending.values) {
      timer.cancel();
    }
    super.dispose();
  }
}
