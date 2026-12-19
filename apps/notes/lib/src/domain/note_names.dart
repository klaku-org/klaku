import 'markdown/markdown.dart';

/// How note files are named, matching Obsidian's conventions so the notes
/// folder works as an Obsidian vault: the title (`Groceries.md`), with
/// `Groceries 1.md` for a second note with the same title. A note without a
/// title is named after when it was first written
/// (`Untitled 2026-12-08 14.32.md`) and keeps that name until it gets a title.
/// Its first line is the start of its text and changes as it's written, and
/// renaming the file on every change would break links to it and upset sync
/// tools.

/// The file name (without extension) for a note with [text]: its title, minus
/// characters that a file name or a `[[link]]` can't contain. Null if the note
/// has no title.
String? nameFor(String text) {
  var name = (markdownHeading(text) ?? '')
      .replaceAll(_unsafe, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      // Not hidden, and nothing a filesystem trims off the end.
      .replaceFirst(RegExp(r'^\.+'), '')
      .replaceFirst(RegExp(r'[. ]+$'), '');
  if (name.length > _maxLength) name = name.substring(0, _maxLength).trimRight();
  return name.isEmpty ? null : name;
}

/// The name for a note without a title: its creation time to the minute, e.g.
/// `Untitled 2026-12-08 14.32`.
String untitledName(DateTime when) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'Untitled ${when.year}-${two(when.month)}-${two(when.day)} ${two(when.hour)}.${two(when.minute)}';
}

final _untitled = RegExp(r'^Untitled \d{4}-\d{2}-\d{2} \d{2}\.\d{2}( \d+)?$');

/// The name for a note with [text] when it's first written at [when]: from its
/// title, or from the time if it has none.
String firstNameFor(String text, DateTime when) => nameFor(text) ?? untitledName(when);

/// Characters Obsidian doesn't allow in file names: those file systems forbid,
/// and those that would break a `[[link]]`.
final _unsafe = RegExp(r'[\\/:*?"<>|#^\[\]]');

/// Long titles are truncated to this length, well within any file system's
/// limit.
const _maxLength = 100;

/// [name] without its extension: `Groceries 1.md` gives `Groceries 1`.
String stemOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

/// [name]'s extension, including the dot, e.g. `.md`.
String extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot);
}

/// The first of `stem.ext`, `stem 1.ext`, `stem 2.ext`, … that [isTaken]
/// reports as free.
String uniqueName(String stem, String extension, bool Function(String name) isTaken) {
  var name = '$stem$extension';
  for (var n = 1; isTaken(name); n++) {
    name = '$stem $n$extension';
  }
  return name;
}

/// Whether the app named the file [name], and so may rename it when [text]'s
/// title changes: either named after that title (possibly with a number
/// suffix), or a timestamp name waiting for a title. A file named any other way
/// was named by the user, and keeps its name.
bool followsTitle(String name, String text) {
  final stem = stemOf(name);
  final title = nameFor(text);
  return _untitled.hasMatch(stem) || (title != null && _isNamed(stem, title));
}

/// Whether [name] needs no rename for [text]: it's already named after the
/// title, or there is no title. A note is never renamed because of its body
/// text alone.
bool hasNameFor(String name, String text) {
  final title = nameFor(text);
  return title == null || _isNamed(stemOf(name), title);
}

// Compared whole, so `Groceries 2024` is not taken for a second `Groceries`.
bool _isNamed(String stem, String title) => stem == title || RegExp('^${RegExp.escape(title)} \\d+\$').hasMatch(stem);

/// The file name format used before notes were named after their titles, e.g.
/// `20261204-120000-0a1b2.txt`.
final legacyName = RegExp(r'^\d{8}-\d{6}-[0-9a-f]{5}\.txt$');
