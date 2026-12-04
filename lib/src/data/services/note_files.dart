import 'dart:convert';
import 'dart:io';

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

  /// Notes in `$KLAKU_NOTES_DIR` or `~/Notes`, with their layout in
  /// `$XDG_STATE_HOME/klaku-notes`.
  static Future<NoteFiles> locate() async {
    final env = Platform.environment;
    final home = env['HOME'] ?? env['USERPROFILE'] ?? '.';
    final state = env['XDG_STATE_HOME'] ?? '$home/.local/state';
    final files = NoteFiles(
      notesDir: Directory(env['KLAKU_NOTES_DIR'] ?? '$home/Notes'),
      layoutFile: File('$state/klaku-notes/notes.json'),
    );
    await _adoptLayout(File('$state/sticky-notes/notes.json'), files.layoutFile);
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
