import 'markdown/markdown.dart';

/// What a note's file is called, the way Obsidian names them: its title,
/// `Groceries.md`, and `Groceries 1.md` beside another of the same name.

/// The name a note with [text] is given, without its extension: its title,
/// less what a file name or a `[[link]]` to it cannot hold.
String nameFor(String text) {
  var name = (markdownTitle(text) ?? '')
      .replaceAll(_unsafe, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      // Not hidden, and nothing a filesystem trims off the end.
      .replaceFirst(RegExp(r'^\.+'), '')
      .replaceFirst(RegExp(r'[. ]+$'), '');
  if (name.length > _maxLength) name = name.substring(0, _maxLength).trimRight();
  return name.isEmpty ? 'Untitled' : name;
}

/// What Obsidian will not have in a file name: what filesystems forbid, and
/// what would break a `[[link]]`.
final _unsafe = RegExp(r'[\\/:*?"<>|#^\[\]]');

/// Long titles are cut, well inside any filesystem's limit.
const _maxLength = 100;

/// [name] without its extension: `Groceries 1.md` is `Groceries 1`.
String stemOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

/// [name]'s extension, dot included: `.md`.
String extensionOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot);
}

/// `stem.ext`, or `stem 1.ext`, `stem 2.ext`… the first [isTaken] allows.
String uniqueName(String stem, String extension, bool Function(String name) isTaken) {
  var name = '$stem$extension';
  for (var n = 1; isTaken(name); n++) {
    name = '$stem $n$extension';
  }
  return name;
}

/// Whether the file [name] is named after its [text]'s title, perhaps with a
/// number after it. Only such files are renamed when the title changes; one
/// named some other way was named by someone, and keeps it.
bool isNamedForTitle(String name, String text) {
  final stem = stemOf(name);
  final title = nameFor(text);
  // Compared whole, so `Groceries 2024` is not taken for a second `Groceries`.
  return stem == title || RegExp('^${RegExp.escape(title)} \\d+\$').hasMatch(stem);
}

/// The names notes had before they were named for their titles:
/// `20261204-120000-0a1b2.txt`.
final legacyName = RegExp(r'^\d{8}-\d{6}-[0-9a-f]{5}\.txt$');
