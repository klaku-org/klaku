import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'note.dart';
import 'note_host.dart';
import 'palette.dart';

/// Every note, and the two places they are kept.
///
/// A note's words are `<id>.txt` in [notesDir], holding the text and nothing
/// else, so the folder can be grepped, synced, and opened in any editor. Its
/// colour, size, position and whether it was open go in [layoutFile], away
/// from the notes. That file is a cache: missing, unreadable or stale, it
/// costs notes their colour and place, and nothing more.
///
/// A note with no words is never written. Creating one and closing it again
/// leaves nothing behind.
class NoteStore extends NoteBook {
  NoteStore._(this.notesDir, this.layoutFile);

  final Directory notesDir;
  final File layoutFile;
  final Map<String, Note> _notes = {};
  final Map<String, Timer> _pendingText = {};
  Timer? _pendingLayout;

  static const _settle = Duration(milliseconds: 300);

  /// Notes from `$KLAKU_NOTES_DIR` or `~/Notes`, with their layout from
  /// `$XDG_STATE_HOME/klaku-notes`.
  static Future<NoteStore> open({Directory? notesDir, File? layoutFile}) async {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    notesDir ??= Directory(env['KLAKU_NOTES_DIR'] ?? '$home/Notes');
    if (layoutFile == null) {
      final state = env['XDG_STATE_HOME'] ?? '$home/.local/state';
      layoutFile = File('$state/klaku-notes/notes.json');
      await _adoptLayout(File('$state/sticky-notes/notes.json'), layoutFile);
    }
    final store = NoteStore._(notesDir, layoutFile);
    await store._load();
    return store;
  }

  /// Moves the layout kept before the app was named Klaku Notes to where it
  /// is kept now, once, so notes keep their colours and places.
  static Future<void> _adoptLayout(File old, File current) async {
    if (await current.exists() || !await old.exists()) return;
    try {
      await current.parent.create(recursive: true);
      await old.rename(current.path);
    } on FileSystemException {
      // The layout is a cache; starting without it costs colours, not notes.
    }
  }

  /// Newest first, the order the list shows them in.
  List<Note> get notes => _notes.values.toList()..sort((a, b) => b.modified.compareTo(a.modified));

  @override
  Note? operator [](String id) => _notes[id];

  Future<void> _load() async {
    if (await notesDir.exists()) {
      await for (final entity in notesDir.list()) {
        if (entity is! File || !entity.path.endsWith('.txt')) continue;
        final name = entity.uri.pathSegments.last;
        final id = name.substring(0, name.length - '.txt'.length);
        try {
          _notes[id] = Note(id: id, text: await entity.readAsString(), modified: await entity.lastModified());
        } on FileSystemException {
          continue; // Unreadable is the same as absent; the file is left alone.
        } on FormatException {
          continue; // Not UTF-8, so not a note this app wrote.
        }
      }
    }

    final layouts = await _readLayouts();
    for (final MapEntry(:key, :value) in layouts.entries) {
      if (value is Map<String, Object?>) _notes[key]?.applyLayout(value);
    }
  }

  Future<Map<String, Object?>> _readLayouts() async {
    try {
      final json = jsonDecode(await layoutFile.readAsString());
      if (json is Map<String, Object?> && json['notes'] is Map<String, Object?>) {
        return json['notes']! as Map<String, Object?>;
      }
    } on FileSystemException {
      // No layout yet.
    } on FormatException {
      // A cache that cannot be read is an empty cache.
    }
    return const {};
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
    note
      ..text = text
      ..modified = DateTime.now();
    _pendingText[id]?.cancel();
    _pendingText[id] = Timer(_settle, () => _writeText(id));
    notifyListeners();
  }

  @override
  void setColor(String id, NoteColor color) {
    final note = _notes[id];
    if (note == null || note.color == color) return;
    note.color = color;
    _scheduleLayout();
    notifyListeners();
  }

  void setOpen(String id, {required bool open}) {
    final note = _notes[id];
    if (note == null || note.open == open) return;
    note.open = open;
    _scheduleLayout();
    notifyListeners();
  }

  /// Where a window ended up. Not announced: nothing draws a note's frame
  /// except the window manager, so nobody has to rebuild for it.
  void setFrame(String id, {required Size size, Offset? position}) {
    final note = _notes[id];
    if (note == null) return;
    if (note.size == size && (position == null || note.position == position)) return;
    note.size = size;
    if (position != null) note.position = position;
    _scheduleLayout();
  }

  Future<void> delete(String id) async {
    if (_notes.remove(id) == null) return;
    _pendingText.remove(id)?.cancel();
    notifyListeners();
    await _deleteFile(id);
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

  File _fileFor(String id) => File('${notesDir.path}/$id.txt');

  Future<void> _writeText(String id) async {
    _pendingText.remove(id);
    final note = _notes[id];
    if (note == null) return;
    // A note emptied out is a note that is not there, on disk as in the list.
    if (note.isEmpty) return _deleteFile(id);
    await _writeAtomically(_fileFor(id), note.text);
  }

  Future<void> _deleteFile(String id) async {
    try {
      await _fileFor(id).delete();
    } on PathNotFoundException {
      // Never written, which is the usual case for an empty note.
    }
  }

  void _scheduleLayout() {
    _pendingLayout?.cancel();
    _pendingLayout = Timer(_settle, () {
      _pendingLayout = null;
      _writeLayout();
    });
  }

  Future<void> _writeLayout() async {
    final json = {
      'notes': {
        for (final note in _notes.values)
          if (!note.isEmpty) note.id: note.layoutToJson(),
      },
    };
    await _writeAtomically(layoutFile, const JsonEncoder.withIndent('  ').convert(json));
  }

  /// Writes beside the target and renames over it, so a crash mid-write leaves
  /// the old note rather than half of the new one.
  static Future<void> _writeAtomically(File file, String contents) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }

  @override
  void dispose() {
    for (final timer in _pendingText.values) {
      timer.cancel();
    }
    _pendingLayout?.cancel();
    super.dispose();
  }

  @visibleForTesting
  bool get hasPendingWrites => _pendingText.isNotEmpty || _pendingLayout != null;
}
