import 'dart:convert';
// The one type package:file does not pass on. Only a real folder's watch
// makes one, so on the web this is never reached.
import 'dart:io' show FileSystemMoveEvent;

import 'package:file/file.dart';

/// Where notes are kept, and nothing about what a note is: a folder of
/// files on a [FileSystem] — the disk's on the desktop and the phone, one in
/// memory for the web demo and tests.
///
/// A note's words are a file of their own in [folder], named for its title
/// (`Groceries.md`) and holding the text and nothing else, so the folder can
/// be grepped, synced, and opened in any editor, Obsidian included. The
/// layout of every note goes in the file at [layoutPath], as one JSON object
/// keyed by file name.
class NoteFiles {
  NoteFiles({required this.fs, required String folder, required this.layoutPath})
      : folder = fs.directory(folder).absolute.path;

  final FileSystem fs;

  /// The folder the notes are in, as an absolute path.
  final String folder;

  final String layoutPath;

  Directory get _dir => fs.directory(folder);

  /// Whether [name] is a note: markdown, or plain text, and not hidden.
  static bool isNote(String name) => !name.startsWith('.') && (name.endsWith('.md') || name.endsWith('.txt'));

  /// Every readable note in [folder], by file name: `Groceries.md`.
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

  /// One note's words as they are now, or null when its file is gone or
  /// cannot be read. Not UTF-8 is not a note: the file is left alone.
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

  /// What happens to the notes' files, as the folder reports it: written,
  /// made or deleted, by this app or anything else, and renamed. A file
  /// system that cannot watch reports nothing, as when nothing else changes
  /// the notes.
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
      if (event case FileSystemMoveEvent(:final destination?)) {
        return NoteFileMoved(nameOf(event.path), nameOf(destination));
      }
      // Moved out of the folder is gone from it.
      return NoteFileChanged(nameOf(event.path));
    });
  }

  bool exists(String name) => _file(name).existsSync();

  Future<void> writeNote(String name, String text) => _writeAtomically(_file(name), text);

  Future<void> deleteNote(String name) async {
    try {
      await _file(name).delete();
    } on FileSystemException {
      // Already gone is deleted; anything else is not.
      if (await _file(name).exists()) rethrow;
    }
  }

  /// Renames the note [from] to [to], which must not be taken: a rename onto
  /// a file that is there would replace it. Throws a [NoteFilesException]
  /// when it cannot.
  Future<void> renameNote(String from, String to) async {
    if (exists(to)) throw NoteFilesException('$to is taken');
    try {
      await _file(from).rename(pathOf(to));
    } on FileSystemException catch (e) {
      throw NoteFilesException(_reason(e));
    }
  }

  /// Each note's layout by file name, or nothing when there is no layout to
  /// read.
  Future<Map<String, Object?>> readLayouts() async {
    try {
      final json = jsonDecode(await fs.file(layoutPath).readAsString());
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

  Future<void> writeLayouts(Map<String, Object?> layouts) =>
      _writeAtomically(fs.file(layoutPath), const JsonEncoder.withIndent('  ').convert({'notes': layouts}));

  /// Where the note [name] is.
  String pathOf(String name) => fs.path.join(folder, name);

  /// The name of the note at [path], if that is a note in [folder], however
  /// the folder was reached: by a link, or relative to here.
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

  /// Makes the folder at [path] ready to keep notes in, and gives its absolute
  /// path. Throws a [NoteFilesException] when it cannot.
  Future<String> makeFolder(String path) async {
    try {
      return (await fs.directory(path).create(recursive: true)).absolute.path;
    } on FileSystemException catch (e) {
      throw NoteFilesException(_reason(e));
    }
  }

  File _file(String name) => fs.file(pathOf(name));

  static String _reason(FileSystemException e) => e.osError?.message ?? e.message;

  /// Writes beside the target and renames over it, so a crash mid-write leaves
  /// the old note rather than half of the new one.
  static Future<void> _writeAtomically(File file, String contents) async {
    await file.parent.create(recursive: true);
    // Hidden, so neither this app nor a file manager takes it for a note.
    final temp = file.parent.childFile('.${file.basename}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }
}

/// A short name for the folder at [absolutePath] that is the same in every
/// run, for files kept per notes folder.
String folderKey(String absolutePath) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(absolutePath)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// Why notes could not be kept as asked, in words fit to show.
class NoteFilesException implements Exception {
  const NoteFilesException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Something that happened to a file in the notes folder.
sealed class NoteFileEvent {
  const NoteFileEvent();
}

/// [name] was written, made or deleted; read it to find out which.
final class NoteFileChanged extends NoteFileEvent {
  const NoteFileChanged(this.name);
  final String name;
}

/// [from] was renamed [to], within the folder. Either may not be a note: a
/// temporary file renamed into place, a note renamed to something else.
final class NoteFileMoved extends NoteFileEvent {
  const NoteFileMoved(this.from, this.to);
  final String from;
  final String to;
}
