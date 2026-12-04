import 'dart:convert';
import 'dart:io';

import 'settings_file.dart';

/// The two places desktop notes are kept on disk, and nothing about what a
/// note is.
///
/// A note's words are `<id>.txt` in [notesDir], holding the text and nothing
/// else, so the folder can be grepped, synced, and opened in any editor. The
/// layout of every note goes in [layoutFile], as one JSON object keyed by id.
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

  /// Every readable `.txt` in [notesDir].
  Future<List<({String id, String text, DateTime modified})>> readTexts() async {
    final texts = <({String id, String text, DateTime modified})>[];
    if (!await notesDir.exists()) return texts;
    await for (final entity in notesDir.list()) {
      if (entity is! File || !entity.path.endsWith('.txt')) continue;
      final name = entity.uri.pathSegments.last;
      final id = name.substring(0, name.length - '.txt'.length);
      try {
        texts.add((id: id, text: await entity.readAsString(), modified: await entity.lastModified()));
      } on FileSystemException {
        continue; // Unreadable is the same as absent; the file is left alone.
      } on FormatException {
        continue; // Not UTF-8, so not a note this app wrote.
      }
    }
    return texts;
  }

  /// One note's words as they are on disk now, or null when its file is gone
  /// or cannot be read.
  Future<({String text, DateTime modified})?> readText(String id) async {
    final file = _fileFor(id);
    try {
      return (text: await file.readAsString(), modified: await file.lastModified());
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// The ids of notes whose files may have changed, as the folder reports
  /// them: written, made, deleted or renamed, by this app or anything else.
  Stream<String> watchTexts() async* {
    await notesDir.create(recursive: true);
    yield* notesDir
        .watch()
        .expand((event) => [event.path, if (event is FileSystemMoveEvent) ?event.destination])
        .where((path) => path.endsWith('.txt'))
        .map((path) {
      final name = path.substring(path.lastIndexOf('/') + 1);
      return name.substring(0, name.length - '.txt'.length);
    });
  }

  Future<void> writeText(String id, String text) => _writeAtomically(_fileFor(id), text);

  Future<void> deleteText(String id) async {
    try {
      await _fileFor(id).delete();
    } on PathNotFoundException {
      // Never written, which is the usual case for an empty note.
    }
  }

  /// Each note's layout by id, or nothing when there is no layout to read.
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

  File _fileFor(String id) => File('${notesDir.path}/$id.txt');

  /// Writes beside the target and renames over it, so a crash mid-write leaves
  /// the old note rather than half of the new one.
  static Future<void> _writeAtomically(File file, String contents) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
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
