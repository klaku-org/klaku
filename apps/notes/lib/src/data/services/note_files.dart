import 'dart:convert';
// The one type package:file does not pass on. Only a real folder's watch
// makes one, so on the web this is never reached.
import 'dart:io' show FileSystemMoveEvent;

import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart' show FolderLayout, FolderLayoutFile, JsonFile, writeAtomically;
import 'package:klaku_ui/klaku_ui.dart' show KSwatchName;

/// Note storage, with no knowledge of what a note is: a folder of files on a
/// [FileSystem], the real disk on desktop and phone, or an in-memory one for
/// the web demo and tests.
///
/// Each note's text is its own file in [folder], named after its title
/// (`Groceries.md`) and containing only the text, so the folder can be grepped,
/// synced, and opened in any editor, including Obsidian. Each note's color is
/// kept in the folder's own layout, which Klaku Files reads and writes too
/// ([readSwatches]); where each note's window is goes in the file at
/// [layoutPath], as one JSON object keyed by file name, since that belongs to
/// this device alone.
class NoteFiles {
  NoteFiles({required this.fs, required String folder, this.layoutPath}) : folder = fs.directory(folder).absolute.path;

  final FileSystem fs;

  /// The notes folder, as an absolute path.
  final String folder;

  /// Null where notes have no windows of their own to keep, as when Files
  /// shows them.
  final String? layoutPath;

  Directory get _dir => fs.directory(folder);

  /// Whether [name] is a note: a markdown or plain text file that isn't hidden.
  static bool isNote(String name) => !name.startsWith('.') && (name.endsWith('.md') || name.endsWith('.txt'));

  /// Every readable note in [folder], by file name, e.g. `Groceries.md`.
  Future<List<({String name, String text, DateTime modified})>> readNotes() async {
    final notes = <({String name, String text, DateTime modified})>[];
    if (!await _dir.exists()) return notes;
    await for (final entity in _dir.list()) {
      final name = entity.basename;
      if (entity is! File || !isNote(name)) continue;
      if (await readNote(name) case final note?) notes.add((name: name, text: note.text, modified: note.modified));
    }
    return notes;
  }

  /// One note's current text, or null if its file is gone or unreadable. A file
  /// that isn't valid UTF-8 isn't treated as a note and is left untouched.
  Future<({String text, DateTime modified})?> readNote(String name) async {
    final file = _file(name);
    try {
      return (text: await file.readAsString(), modified: await file.lastModified());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Changes to the notes' files as the folder reports them: files written,
  /// created or deleted (by this app or anything else), and renames. On a file
  /// system that can't watch, nothing is reported.
  Stream<NoteFileEvent> watchNotes() async* {
    await _dir.create(recursive: true);
    final Stream<FileSystemEvent> events;
    try {
      events = _dir.watch();
    } on UnsupportedError {
      return;
    }
    String nameOf(String path) => fs.path.basename(path);
    yield* events.map((event) {
      // Written by renaming a temporary file over it.
      if (event case FileSystemMoveEvent(:final destination?) when nameOf(destination) == FolderLayoutFile.name) {
        return const FolderLayoutChanged();
      }
      if (nameOf(event.path) == FolderLayoutFile.name) return const FolderLayoutChanged();
      if (event case FileSystemMoveEvent(:final destination?)) {
        return NoteFileMoved(nameOf(event.path), nameOf(destination));
      }
      // Moved out of the folder is gone from it.
      return NoteFileChanged(nameOf(event.path));
    });
  }

  bool exists(String name) => _file(name).existsSync();

  Future<void> writeNote(String name, String text) => writeAtomically(_file(name), text);

  Future<void> deleteNote(String name) async {
    try {
      await _file(name).delete();
    } on FileSystemException {
      // Already gone is deleted; anything else is not.
      if (await _file(name).exists()) rethrow;
    }
  }

  /// Renames note [from] to [to], which must not exist, since renaming onto an
  /// existing file would replace it. Throws a [NoteFilesException] on failure.
  Future<void> renameNote(String from, String to) async {
    if (exists(to)) throw NoteFilesException('$to is taken');
    try {
      await _file(from).rename(pathOf(to));
    } on FileSystemException catch (e) {
      throw NoteFilesException(_reason(e));
    }
  }

  /// Each note's layout by file name, or an empty map if there's no readable
  /// layout.
  Future<Map<String, Object?>> readLayouts() async => switch (layoutPath) {
    final path? => switch (await JsonFile(fs.file(path)).readMap()) {
      {'notes': final Map<String, Object?> notes} => notes,
      _ => const {},
    },
    null => const {},
  };

  /// Saves each note's layout by file name. Does nothing without a
  /// [layoutPath].
  Future<void> writeLayouts(Map<String, Object?> layouts) async {
    if (layoutPath case final path?) await JsonFile(fs.file(path)).write({'notes': layouts});
  }

  /// The tile color of each file in [folder], by name, as the folder's layout
  /// keeps it for Klaku Files and every app that shows the folder.
  Future<Map<String, KSwatchName>> readSwatches() async => (await FolderLayoutFile(fs, folder).read()).swatches;

  /// Applies [change] to the folder's layout as it is on disk. Throws a
  /// [FileSystemException] if the folder can't be written.
  Future<void> updateFolderLayout(FolderLayout Function(FolderLayout layout) change) =>
      FolderLayoutFile(fs, folder).update(change);

  /// The path of note [name].
  String pathOf(String name) => fs.path.join(folder, name);

  /// The name of the note at [path] if it's a note in [folder], however the
  /// folder was reached: through a symlink or a relative path.
  Future<String?> nameAt(String path) async {
    final file = fs.file(path);
    final name = file.basename;
    if (!isNote(name)) return null;
    try {
      final same = await file.parent.resolveSymbolicLinks() == await _dir.resolveSymbolicLinks();
      return same ? name : null;
    } on FileSystemException {
      return null;
    }
  }

  /// Creates the folder at [path] for notes, if needed, and returns its
  /// absolute path. Throws a [NoteFilesException] on failure.
  Future<String> makeFolder(String path) async {
    try {
      return (await fs.directory(path).create(recursive: true)).absolute.path;
    } on FileSystemException catch (e) {
      throw NoteFilesException(_reason(e));
    }
  }

  File _file(String name) => fs.file(pathOf(name));

  static String _reason(FileSystemException e) => e.osError?.message ?? e.message;
}

/// A short, stable identifier for the folder at [absolutePath], for naming
/// files kept per notes folder.
String folderKey(String absolutePath) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(absolutePath)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Why notes couldn't be stored as requested, with a message for display.
class NoteFilesException implements Exception {
  const NoteFilesException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A change to a file in the notes folder.
sealed class NoteFileEvent {
  const NoteFileEvent();
}

/// [name] was written, created or deleted; read it to find out which.
final class NoteFileChanged extends NoteFileEvent {
  const NoteFileChanged(this.name);
  final String name;
}

/// The folder's layout was written, by this app or another, such as Files
/// coloring a note's tile.
final class FolderLayoutChanged extends NoteFileEvent {
  const FolderLayoutChanged();
}

/// [from] was renamed to [to] within the folder. Either may not be a note, e.g.
/// a temporary file renamed into place, or a note renamed to a non-note name.
final class NoteFileMoved extends NoteFileEvent {
  const NoteFileMoved(this.from, this.to);
  final String from;
  final String to;
}
