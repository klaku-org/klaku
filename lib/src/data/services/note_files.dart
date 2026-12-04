import 'dart:convert';
import 'dart:io';

import 'settings_file.dart';

/// The two places desktop notes are kept on disk, and nothing about what a
/// note is.
///
/// A note's words are a file of their own in [notesDir], named for its title
/// (`Groceries.md`) and holding the text and nothing else, so the folder can
/// be grepped, synced, and opened in any editor, Obsidian included. The
/// layout of every note goes in [layoutFile], as one JSON object keyed by
/// file name.
class NoteFiles {
  NoteFiles({required this.notesDir, required this.layoutFile});

  final Directory notesDir;
  final File layoutFile;

  /// The default home of the notes: `~/Notes`.
  static Directory get defaultNotesDir {
    final env = Platform.environment;
    return Directory('${env['HOME'] ?? env['USERPROFILE'] ?? '.'}/Notes');
  }

  /// Notes in `$KLAKU_NOTES_DIR`, else the folder chosen in [settings], else
  /// [defaultNotesDir]; their layout in `$XDG_STATE_HOME/klaku-notes`, one
  /// file per folder, so going back to a folder finds its notes where they
  /// were left.
  static Future<NoteFiles> locate({SettingsFile? settings}) async {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    final state = env['XDG_STATE_HOME'] ?? '$home/.local/state';
    final chosen = env['KLAKU_NOTES_DIR'];
    final notesDir = chosen != null ? Directory(chosen) : await settings?.notesDir() ?? defaultNotesDir;
    // The default folder keeps the layout file it has always had.
    final isDefault = notesDir.absolute.path == defaultNotesDir.absolute.path;
    final files = NoteFiles(
      notesDir: notesDir,
      layoutFile: File('$state/klaku-notes/${isDefault ? 'notes' : 'notes-${folderKey(notesDir)}'}.json'),
    );
    if (isDefault) await _adoptLayout(File('$state/sticky-notes/notes.json'), files.layoutFile);
    return files;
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

  /// Whether the file [name] in [notesDir] is a note: markdown, or plain
  /// text, and not hidden.
  static bool isNote(String name) => !name.startsWith('.') && (name.endsWith('.md') || name.endsWith('.txt'));

  /// Every readable note in [notesDir], by file name: `Groceries.md`.
  Future<List<({String name, String text, DateTime modified})>> readNotes() async {
    final notes = <({String name, String text, DateTime modified})>[];
    if (!await notesDir.exists()) return notes;
    await for (final entity in notesDir.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is! File || !isNote(name)) continue;
      if (await readNote(name) case final note?) notes.add((name: name, text: note.text, modified: note.modified));
    }
    return notes;
  }

  /// One note's words as they are on disk now, or null when its file is gone
  /// or cannot be read. Not UTF-8 is not a note: the file is left alone.
  Future<({String text, DateTime modified})?> readNote(String name) async {
    final file = fileOf(name);
    try {
      return (text: await file.readAsString(), modified: await file.lastModified());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// What happens to the notes' files, as the folder reports it: written,
  /// made or deleted, by this app or anything else, and renamed.
  Stream<NoteFileEvent> watchNotes() async* {
    await notesDir.create(recursive: true);
    String nameOf(String path) => path.substring(path.lastIndexOf('/') + 1);
    yield* notesDir.watch().map((event) {
      if (event case FileSystemMoveEvent(:final destination?)) {
        return NoteFileMoved(nameOf(event.path), nameOf(destination));
      }
      // Moved out of the folder is gone from it.
      return NoteFileChanged(nameOf(event.path));
    });
  }

  bool exists(String name) => fileOf(name).existsSync();

  Future<void> writeNote(String name, String text) => _writeAtomically(fileOf(name), text);

  Future<void> deleteNote(String name) async {
    try {
      await fileOf(name).delete();
    } on PathNotFoundException {
      // Already gone.
    }
  }

  /// Renames the note [from] to [to], which must not be taken: a rename onto
  /// a file that is there would replace it.
  Future<void> renameNote(String from, String to) async {
    if (exists(to)) throw FileSystemException('Already taken', fileOf(to).path);
    await fileOf(from).rename(fileOf(to).path);
  }

  /// Each note's layout by file name, or nothing when there is no layout to
  /// read.
  Future<Map<String, Object?>> readLayouts() async {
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

  Future<void> writeLayouts(Map<String, Object?> layouts) =>
      _writeAtomically(layoutFile, const JsonEncoder.withIndent('  ').convert({'notes': layouts}));

  File fileOf(String name) => File('${notesDir.path}/$name');

  /// Writes beside the target and renames over it, so a crash mid-write leaves
  /// the old note rather than half of the new one.
  static Future<void> _writeAtomically(File file, String contents) async {
    await file.parent.create(recursive: true);
    // Hidden, so neither this app nor a file manager takes it for a note.
    final temp = File('${file.parent.path}/.${file.uri.pathSegments.last}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }
}

/// A short name for [dir] that is the same in every run, for files kept per
/// notes folder.
String folderKey(Directory dir) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(dir.absolute.path)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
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
