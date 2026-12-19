import 'dart:async';
import 'dart:ui';

import 'package:file/file.dart' show FileSystemException;
import 'package:flutter/foundation.dart';
import 'package:klaku_app/klaku_app.dart' show FolderLayout;
import 'package:klaku_ui/klaku_ui.dart' show KSwatchName;

import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../../domain/note_names.dart';
import '../services/note_files.dart';
import 'note_book.dart';

/// All desktop notes, stored through [NoteFiles].
///
/// The text is the note, stored in a file named after its title
/// (`Groceries.md`), using the same naming as Obsidian so the folder stays
/// usable as a vault. A note without a title is named after when it was first
/// written (`Untitled 2026-12-08 14.32.md`) until it gets one.
///
/// Its color is its tile's color in Klaku Files, kept in the folder's layout
/// and followed as Files or anything else changes it; the default color is
/// kept as no color at all. Its window's size, position and open state belong
/// to this device, stored separately and keyed by file name. Both are only
/// caches: if one is missing, unreadable or stale, notes lose their color or
/// position, nothing more.
///
/// A note's id identifies it for this run only, not its file. The file is
/// renamed when the title changes, but the note keeps its id, and its window,
/// through that and through renames made outside the app.
///
/// A note with no text is never written to disk, so creating one and closing it
/// leaves nothing behind.
class NoteStore extends NoteBook {
  NoteStore._(this._files);

  final NoteFiles _files;
  final Map<String, Note> _notes = {};

  /// The file name of each written note, by id. Notes not yet written have
  /// none.
  final Map<String, String> _names = {};

  /// The notes whose file name follows their title. A file named any other way
  /// was named by the user, and keeps its name.
  final Set<String> _following = {};

  final Map<String, Timer> _pendingText = {};
  final Map<String, Timer> _pendingRename = {};
  Timer? _pendingLayout;
  Timer? _pendingColors;

  /// Changes to the folder's layout still being written. While any is, the
  /// layout on disk is behind the notes' colors here, so it isn't read back.
  final _coloring = <Future<void>>{};

  /// Each note's pending file operations, chained so a rename never happens in
  /// the middle of a write to the old name.
  final Map<String, Future<void>> _fileWork = {};

  StreamSubscription<NoteFileEvent>? _watch;
  final Map<String, Timer> _pendingReads = {};

  static const _settle = Duration(milliseconds: 300);

  /// How long a title must stay unchanged before the file is renamed to match,
  /// so typing `Groceries` doesn't leave `G.md`, `Gr.md`, … behind for sync
  /// tools.
  static const _renameSettle = Duration(seconds: 2);

  /// Opens the notes in [files]' folder.
  ///
  /// With [adoptOldNames], notes named by time, as earlier versions of Klaku
  /// Notes named them, are renamed for their titles. Only Notes does that, in
  /// its own folder: an app showing notes in any folder, such as Files, leaves
  /// the names it finds.
  static Future<NoteStore> open(NoteFiles files, {bool adoptOldNames = false}) async {
    final store = NoteStore._(files);
    await store._load(adoptOldNames: adoptOldNames);
    return store;
  }

  String get folder => _files.folder;

  /// Creates the folder at [path] for notes, if needed, and returns its
  /// absolute path. Throws a [NoteFilesException] on failure.
  Future<String> makeFolder(String path) => _files.makeFolder(path);

  /// All notes, oldest first, the order the list shows them in.
  List<Note> get notes => _notes.values.toList()..sort((a, b) => a.modified.compareTo(b.modified));

  @override
  Note? operator [](String id) => _notes[id];

  /// The file path of note [id], or null if it hasn't been written yet.
  /// Listeners are told when it changes: written, renamed, or deleted.
  String? pathOf(String id) => switch (_names[id]) {
    final name? => _files.pathOf(name),
    null => null,
  };

  /// The id of the note at [path], reading it immediately if the folder watcher
  /// hasn't picked it up yet. Null if [path] isn't a note in this folder.
  Future<String?> noteAt(String path) async {
    final name = await _files.nameAt(path);
    if (name == null) return null;
    if (_idOf(name) case final id?) return id;
    final onDisk = await _files.readNote(name);
    if (onDisk == null) return null;
    // Read in the meantime by the watch.
    if (_idOf(name) case final id?) return id;
    final id = newNoteId();
    _notes[id] = Note(id: id, text: onDisk.text, modified: onDisk.modified);
    _names[id] = name;
    if (followsTitle(name, onDisk.text)) _following.add(id);
    _scheduleColors();
    notifyListeners();
    return id;
  }

  String? _idOf(String name) {
    for (final MapEntry(:key, :value) in _names.entries) {
      if (value == name) return key;
    }
    return null;
  }

  /// Whether [name] is taken, by another note or by an existing file. Compared
  /// case-insensitively, as Obsidian and some file systems do.
  bool _isTaken(String name, {String? except}) {
    final lower = name.toLowerCase();
    for (final MapEntry(:key, :value) in _names.entries) {
      if (key != except && value.toLowerCase() == lower) return true;
    }
    return _files.exists(name) && _names[except] != name;
  }

  Future<void> _load({required bool adoptOldNames}) async {
    final layouts = await _files.readLayouts();
    final swatches = await _files.readSwatches();
    // Colors earlier versions kept with the windows, on this device alone.
    final adopted = <String, NoteColor>{};
    var migrated = false;
    for (var (:name, :text, :modified) in await _files.readNotes()) {
      // Layout was keyed by the file's stem when that was the note's id.
      final layout = layouts[name] ?? layouts[stemOf(name)];
      if (adoptOldNames && legacyName.hasMatch(name)) {
        // Named by time before notes were named for their titles: renamed
        // once, the layout going with it.
        final target = uniqueName(firstNameFor(text, modified), '.md', _isTaken);
        try {
          await _files.renameNote(name, target);
          name = target;
          migrated = true;
        } on NoteFilesException {
          // Left as it was; it is a note all the same.
        }
      }
      final id = newNoteId();
      var note = Note(id: id, text: text, modified: modified);
      if (layout is Map<String, Object?>) note = _withLayout(note, layout);
      if (swatches[name] case final swatch?) {
        note = note.copyWith(color: NoteColor.ofSwatch(swatch));
      } else if (note.color != NoteColor.yellow) {
        adopted[name] = note.color;
      }
      _notes[id] = note;
      _names[id] = name;
      if (followsTitle(name, text)) _following.add(id);
    }
    if (adopted.isNotEmpty) {
      await _updateFolderLayout((layout) {
        for (final MapEntry(key: name, value: color) in adopted.entries) {
          layout = layout.recoloured(name, _swatchOf(color));
        }
        return layout;
      });
      // Written again without them, so they're adopted only once.
      migrated = true;
    }
    if (migrated) await _writeLayout();
  }

  /// Keeps up with the folder: notes edited, added, deleted or renamed by
  /// anything else (an editor, a sync tool) update here too. Unsaved typing
  /// takes precedence over the disk, and is written over it once it settles.
  void watchFolder() {
    _watch ??= _files.watchNotes().listen(
      (event) => switch (event) {
        NoteFileMoved(:final from, :final to) => _moved(from, to),
        NoteFileChanged(:final name) => _reread(name),
        FolderLayoutChanged() => _scheduleColors(),
      },
      // Without a watch the app still works; outside edits wait for a restart.
      onError: (Object _) {},
    );
  }

  void _moved(String from, String to) {
    final id = _idOf(from);
    if (id != null && NoteFiles.isNote(to)) {
      // Renamed outside the app: the same note, under its new name. Or this
      // app's own rename, whose echo arrived before the rename finished.
      _names[id] = to;
      final note = _notes[id];
      if (note != null && followsTitle(to, note.text)) {
        _following.add(id);
      } else {
        _following.remove(id);
      }
      _scheduleLayout();
      // Its color is kept by name; whoever renamed it may have moved it.
      _scheduleColors();
      notifyListeners();
      return;
    }
    // A file renamed into place, or a note renamed to what is not a note.
    _reread(from);
    _reread(to);
  }

  /// Re-reads [name] once its file events stop, since one save can produce
  /// several (a temporary file, then a rename).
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
      if (followsTitle(name, onDisk.text)) _following.add(id);
      _scheduleColors();
    } else if (note.text != onDisk.text) {
      _notes[note.id] = note.copyWith(text: onDisk.text, modified: onDisk.modified);
      // Edited elsewhere: the file keeps following only if its name still
      // fits; this app does not rename what another program just wrote.
      if (!followsTitle(name, onDisk.text)) _following.remove(note.id);
    } else {
      return;
    }
    notifyListeners();
  }

  /// Creates a new, empty note. It exists only in memory until it has text.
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
    // One not yet written is colored once it is.
    if (_names[id] case final name?) {
      unawaited(_updateFolderLayout((layout) => layout.recoloured(name, _swatchOf(color))));
    }
    notifyListeners();
  }

  void setOpen(String id, {required bool open}) {
    final note = _notes[id];
    if (note == null || note.open == open) return;
    _notes[id] = note.copyWith(open: open);
    _scheduleLayout();
    notifyListeners();
  }

  /// Records where a window ended up. Doesn't notify listeners: only the window
  /// manager draws a note's frame, so nothing needs to rebuild.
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
    if (name != null) {
      await _serially(id, () => _files.deleteNote(name));
      await _updateFolderLayout((layout) => layout.forgetting(name));
    }
    _scheduleLayout();
  }

  /// Writes everything still pending, including renames. Called before the app
  /// exits, since pending timers would never fire.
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
    await Future.wait(_coloring.toList());
    if (_pendingLayout != null) {
      _pendingLayout!.cancel();
      _pendingLayout = null;
      await _writeLayout();
    }
  }

  /// Runs [work] on note [id]'s file after its earlier operations finish.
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
        await _files.deleteNote(name);
        notifyListeners();
        return _updateFolderLayout((layout) => layout.forgetting(name));
      }
      if (name == null) {
        final named = uniqueName(firstNameFor(note.text, DateTime.now()), '.md', (n) => _isTaken(n, except: id));
        _names[id] = named;
        _scheduleLayout();
        await _files.writeNote(named, note.text);
        notifyListeners();
        // Its color, chosen before it had a file to be kept by.
        final color = _notes[id]?.color ?? note.color;
        if (color != NoteColor.yellow) {
          await _updateFolderLayout((layout) => layout.recoloured(named, _swatchOf(color)));
        }
        return;
      }
      await _files.writeNote(name, note.text);
    });
  }

  /// Renames note [id]'s file to match its title, if it follows its title.
  Future<void> _rename(String id) {
    _pendingRename.remove(id);
    return _serially(id, () async {
      final note = _notes[id];
      final name = _names[id];
      if (note == null || name == null || note.isEmpty || !_following.contains(id)) return;
      if (hasNameFor(name, note.text)) return;
      final target = uniqueName(nameFor(note.text)!, extensionOf(name), (n) => _isTaken(n, except: id));
      try {
        await _files.renameNote(name, target);
        // The folder's echo of it may have told of the new name already.
        final known = _names[id] == target;
        _names[id] = target;
        _scheduleLayout();
        if (!known) notifyListeners();
      } on NoteFilesException {
        // Taken in the meantime, or the old file gone: it keeps its name.
        return;
      }
      // Its color, and its tile's size and place in Files, go with it.
      await _updateFolderLayout((layout) => layout.renamed(name, target));
    });
  }

  /// [color] as the folder's layout keeps it: the default color as none.
  static KSwatchName? _swatchOf(NoteColor color) => color == NoteColor.yellow ? null : color.swatchName;

  /// Applies [change] to the folder's layout. A folder that can't be written
  /// keeps its colors as they were, and the notes keep theirs here.
  Future<void> _updateFolderLayout(FolderLayout Function(FolderLayout layout) change) {
    late final Future<void> work;
    work = () async {
      try {
        await _files.updateFolderLayout(change);
      } on FileSystemException {
        // Not kept; the colors here stand until the app closes.
      } finally {
        _coloring.remove(work);
      }
    }();
    _coloring.add(work);
    return work;
  }

  /// Reads the notes' colors from the folder's layout once its events stop.
  void _scheduleColors() {
    _pendingColors?.cancel();
    _pendingColors = Timer(_settle, _readColors);
  }

  Future<void> _readColors() async {
    _pendingColors = null;
    // A write of this app's own is coming; its event reads the colors again.
    if (_coloring.isNotEmpty) return;
    final swatches = await _files.readSwatches();
    if (_coloring.isNotEmpty) return;
    var changed = false;
    for (final MapEntry(key: id, value: name) in _names.entries) {
      final note = _notes[id];
      final color = NoteColor.ofSwatch(swatches[name]);
      if (note == null || note.color == color) continue;
      _notes[id] = note.copyWith(color: color);
      changed = true;
    }
    if (changed) notifyListeners();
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
    'open': note.open,
    'width': note.size.width,
    'height': note.size.height,
    if (note.position case final position?) ...{'x': position.dx, 'y': position.dy},
  };

  /// [note] with a saved layout applied. Missing or malformed values keep their
  /// defaults. A color is there only from earlier versions, to be adopted into
  /// the folder's layout.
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
    _pendingColors?.cancel();
    super.dispose();
  }

  @visibleForTesting
  bool get hasPendingWrites =>
      _pendingText.isNotEmpty ||
      _pendingRename.isNotEmpty ||
      _fileWork.isNotEmpty ||
      _pendingLayout != null ||
      _coloring.isNotEmpty;
}
