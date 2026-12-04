import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../../domain/note_names.dart';
import '../services/note_files.dart';
import 'note_book.dart';

/// Every desktop note, kept in [NoteFiles].
///
/// The words are the note, in a file named for its title as Obsidian names
/// them: `Groceries.md`. Its colour, size, position and whether it was open
/// are layout, kept apart and keyed by file name; that file is a cache:
/// missing, unreadable or stale, it costs notes their colour and place, and
/// nothing more.
///
/// A note's id is this run's handle on it, not its file: the file is renamed
/// when the title changes, and a note keeps its id, and its window, through
/// that and through renames made outside the app.
///
/// A note with no words is never written. Creating one and closing it again
/// leaves nothing behind.
class NoteStore extends NoteBook {
  NoteStore._(this._files);

  final NoteFiles _files;
  final Map<String, Note> _notes = {};

  /// The file each written note is in, by id. A note not yet written has none.
  final Map<String, String> _names = {};

  /// The notes whose file is named for their title, and so follows it. A file
  /// named some other way was named by someone, and keeps that name.
  final Set<String> _following = {};

  final Map<String, Timer> _pendingText = {};
  final Map<String, Timer> _pendingRename = {};
  Timer? _pendingLayout;

  /// Each note's file work, run one after another, so a rename never lands in
  /// the middle of a write to the old name.
  final Map<String, Future<void>> _fileWork = {};

  StreamSubscription<NoteFileEvent>? _watch;
  final Map<String, Timer> _pendingReads = {};

  static const _settle = Duration(milliseconds: 300);

  /// How long a title stays the same before the file is renamed for it, so
  /// typing `Groceries` does not leave `G.md`, `Gr.md`… in a sync tool's wake.
  static const _renameSettle = Duration(seconds: 2);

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

  /// The file note [id] is in, or null before it is written.
  File? fileOf(String id) => switch (_names[id]) {
        final name? => _files.fileOf(name),
        null => null,
      };

  /// The note in [file], read now if the folder's watch has not caught up
  /// with it yet; null if [file] is not a note in this folder.
  Future<String?> noteIn(File file) async {
    final name = file.uri.pathSegments.last;
    if (!NoteFiles.isNote(name) || !_sameDirectory(file.parent, _files.notesDir)) return null;
    if (_idOf(name) case final id?) return id;
    final onDisk = await _files.readNote(name);
    if (onDisk == null) return null;
    // Read in the meantime by the watch.
    if (_idOf(name) case final id?) return id;
    final id = newNoteId();
    _notes[id] = Note(id: id, text: onDisk.text, modified: onDisk.modified);
    _names[id] = name;
    if (isNamedForTitle(name, onDisk.text)) _following.add(id);
    notifyListeners();
    return id;
  }

  /// Whether [a] and [b] are one folder, however each was reached.
  static bool _sameDirectory(Directory a, Directory b) {
    try {
      return a.resolveSymbolicLinksSync() == b.resolveSymbolicLinksSync();
    } on FileSystemException {
      return false;
    }
  }

  String? _idOf(String name) {
    for (final MapEntry(:key, :value) in _names.entries) {
      if (value == name) return key;
    }
    return null;
  }

  /// Whether [name] is spoken for, by another note or a file already there.
  /// Compared without case, as Obsidian and some filesystems do.
  bool _isTaken(String name, {String? except}) {
    final lower = name.toLowerCase();
    for (final MapEntry(:key, :value) in _names.entries) {
      if (key != except && value.toLowerCase() == lower) return true;
    }
    return _files.exists(name) && _names[except] != name;
  }

  Future<void> _load() async {
    final layouts = await _files.readLayouts();
    var migrated = false;
    for (var (:name, :text, :modified) in await _files.readNotes()) {
      // Layout was keyed by the file's stem when that was the note's id.
      final layout = layouts[name] ?? layouts[stemOf(name)];
      if (legacyName.hasMatch(name)) {
        // Named by time before notes were named for their titles: renamed
        // once, the layout going with it.
        final target = uniqueName(nameFor(text), '.md', (n) => _isTaken(n));
        try {
          await _files.renameNote(name, target);
          name = target;
          migrated = true;
        } on FileSystemException {
          // Left as it was; it is a note all the same.
        }
      }
      final id = newNoteId();
      final note = Note(id: id, text: text, modified: modified);
      _notes[id] = layout is Map<String, Object?> ? _withLayout(note, layout) : note;
      _names[id] = name;
      if (isNamedForTitle(name, text)) _following.add(id);
    }
    if (migrated) await _writeLayout();
  }

  /// Keeps up with the folder: a note edited, added, deleted or renamed by
  /// anything else (an editor, a sync tool) changes here too. Typing not yet
  /// written wins over the disk, and is written over it once it settles.
  void watchFolder() {
    _watch ??= _files.watchNotes().listen(
      (event) => switch (event) {
        NoteFileMoved(:final from, :final to) => _moved(from, to),
        NoteFileChanged(:final name) => _reread(name),
      },
      // Without a watch the app still works; outside edits wait for a restart.
      onError: (Object _) {},
    );
  }

  void _moved(String from, String to) {
    final id = _idOf(from);
    if (id != null && NoteFiles.isNote(to)) {
      // Renamed outside the app: the same note, under its new name.
      _names[id] = to;
      final note = _notes[id];
      if (note != null && isNamedForTitle(to, note.text)) {
        _following.add(id);
      } else {
        _following.remove(id);
      }
      _scheduleLayout();
      return;
    }
    // A file renamed into place, or a note renamed to what is not a note.
    _reread(from);
    _reread(to);
  }

  /// Reads [name] once its events are over: one save is several (a temporary
  /// file, a rename).
  void _reread(String name) {
    if (!NoteFiles.isNote(name)) return;
    _pendingReads[name]?.cancel();
    _pendingReads[name] = Timer(_settle, () => _readBack(name));
  }

  Future<void> _readBack(String name) async {
    _pendingReads.remove(name);
    final onDisk = await _files.readNote(name);
    final id = _idOf(name);
    if (id != null && (_pendingText.containsKey(id) || _fileWork.containsKey(id))) return;
    final note = id == null ? null : _notes[id];
    if (onDisk == null) {
      // Gone from disk.
      if (id == null) return;
      _notes.remove(id);
      _names.remove(id);
      _following.remove(id);
      _pendingRename.remove(id)?.cancel();
      _scheduleLayout();
    } else if (note == null) {
      final id = newNoteId();
      _notes[id] = Note(id: id, text: onDisk.text, modified: onDisk.modified);
      _names[id] = name;
      if (isNamedForTitle(name, onDisk.text)) _following.add(id);
    } else if (note.text != onDisk.text) {
      _notes[note.id] = note.copyWith(text: onDisk.text, modified: onDisk.modified);
      // Edited elsewhere: the file keeps following only if its name still
      // fits; this app does not rename what another program just wrote.
      if (!isNamedForTitle(name, onDisk.text)) _following.remove(note.id);
    } else {
      return;
    }
    notifyListeners();
  }

  /// A new, empty note. It exists in memory until it has words.
  Note create({NoteColor? color}) {
    final note = Note(id: newNoteId(), color: color ?? NoteColor.yellow, open: true);
    _notes[note.id] = note;
    _following.add(note.id);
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
    if (_following.contains(id) && nameFor(note.text) != nameFor(text)) {
      _pendingRename[id]?.cancel();
      _pendingRename[id] = Timer(_renameSettle, () => _rename(id));
    }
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
    _pendingRename.remove(id)?.cancel();
    _following.remove(id);
    notifyListeners();
    final name = _names.remove(id);
    if (name != null) await _serially(id, () => _files.deleteNote(name));
    _scheduleLayout();
  }

  /// Writes everything still waiting to be written, renames included. Called
  /// before the app exits, since a timer that has not fired by then never
  /// will.
  Future<void> flush() async {
    for (final id in _pendingText.keys.toList()) {
      _pendingText.remove(id)?.cancel();
      await _writeText(id);
    }
    for (final id in _pendingRename.keys.toList()) {
      _pendingRename.remove(id)?.cancel();
      await _rename(id);
    }
    await Future.wait(_fileWork.values.toList());
    if (_pendingLayout != null) {
      _pendingLayout!.cancel();
      _pendingLayout = null;
      await _writeLayout();
    }
  }

  /// Runs [work] on note [id]'s file once its earlier work is done.
  Future<void> _serially(String id, Future<void> Function() work) {
    final done = (_fileWork[id] ?? Future<void>.value()).then((_) => work());
    late final Future<void> tracked;
    tracked = done.catchError((Object _) {}).whenComplete(() {
      if (identical(_fileWork[id], tracked)) _fileWork.remove(id);
    });
    _fileWork[id] = tracked;
    return done;
  }

  Future<void> _writeText(String id) {
    _pendingText.remove(id);
    return _serially(id, () async {
      final note = _notes[id];
      if (note == null) return;
      final name = _names[id];
      if (note.isEmpty) {
        // A note emptied out is a note that is not there, on disk as in the
        // list; written again, it takes a name afresh.
        if (name == null) return;
        _names.remove(id);
        _following.add(id);
        _scheduleLayout();
        return _files.deleteNote(name);
      }
      if (name == null) {
        _names[id] = uniqueName(nameFor(note.text), '.md', (n) => _isTaken(n, except: id));
        _scheduleLayout();
      }
      await _files.writeNote(_names[id]!, note.text);
    });
  }

  /// Gives note [id]'s file its title's name, if it follows its title.
  Future<void> _rename(String id) {
    _pendingRename.remove(id);
    return _serially(id, () async {
      final note = _notes[id];
      final name = _names[id];
      if (note == null || name == null || note.isEmpty || !_following.contains(id)) return;
      if (isNamedForTitle(name, note.text)) return;
      final target = uniqueName(nameFor(note.text), extensionOf(name), (n) => _isTaken(n, except: id));
      try {
        await _files.renameNote(name, target);
        _names[id] = target;
        _scheduleLayout();
      } on FileSystemException {
        // Taken in the meantime, or the old file gone: it keeps its name.
      }
    });
  }

  void _scheduleLayout() {
    _pendingLayout?.cancel();
    _pendingLayout = Timer(_settle, () {
      _pendingLayout = null;
      _writeLayout();
    });
  }

  Future<void> _writeLayout() => _files.writeLayouts({
        for (final MapEntry(key: id, value: name) in _names.entries)
          if (_notes[id] case final note? when !note.isEmpty) name: _layoutOf(note),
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
    for (final timer in [..._pendingText.values, ..._pendingRename.values, ..._pendingReads.values]) {
      timer.cancel();
    }
    _pendingLayout?.cancel();
    super.dispose();
  }

  @visibleForTesting
  bool get hasPendingWrites =>
      _pendingText.isNotEmpty || _pendingRename.isNotEmpty || _fileWork.isNotEmpty || _pendingLayout != null;
}
