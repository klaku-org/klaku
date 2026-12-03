import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../note.dart';
import '../note_host.dart';
import '../palette.dart';

@JS('chrome.runtime.sendMessage')
external JSPromise<JSAny?> _sendMessage(JSAny message);

Future<JSObject?> _send(Map<String, Object?> message) async =>
    await _sendMessage(message.jsify()!).toDart as JSObject?;

/// The notes stuck on web pages, as the browser extension keeps them.
///
/// The engine runs in an offscreen document, which can message the
/// extension's service worker but cannot reach `chrome.storage` itself, so
/// every read and write goes through the worker (`extension/background.js`).
/// This side owns a note's words and colour; where it sits on its page is the
/// content script's, in a record of its own.
class ExtensionNoteBook extends NoteBook {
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
    final record = await _send({'type': 'sticky:read', 'id': id});
    final text = record?.getProperty<JSString?>('text'.toJS)?.toDart ?? '';
    final color = record?.getProperty<JSString?>('color'.toJS)?.toDart;
    return _notes[id] = Note(id: id, text: text, color: NoteColor.parse(color), open: true);
  }

  @override
  void setText(String id, String text) {
    final note = _notes[id];
    if (note == null || note.text == text) return;
    note
      ..text = text
      ..modified = DateTime.now();
    _schedule(id);
    notifyListeners();
  }

  @override
  void setColor(String id, NoteColor color) {
    final note = _notes[id];
    if (note == null || note.color == color) return;
    note.color = color;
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
    await _send({'type': 'sticky:write', 'id': id, 'text': note.text, 'color': note.color.name});
  }

  /// Takes the note off its page and out of storage. The page hears about it
  /// from storage and removes the frame.
  Future<void> delete(String id) async {
    _pending.remove(id)?.cancel();
    _notes.remove(id);
    notifyListeners();
    await _send({'type': 'sticky:delete', 'id': id});
  }

  /// A new note on the same page, just below and to the right of [id].
  Future<void> addBeside(String id) => _send({'type': 'sticky:spawn', 'from': id});
}
