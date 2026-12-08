import 'markdown/markdown.dart';

/// What a note's file is called, the way Obsidian names them: its title,
/// `Groceries.md`, and `Groceries 1.md` beside another of the same name. A
/// note without a title is named for when it was first written,
/// `Untitled 2026-12-08 14.32.md`, and keeps that name until it is given a
/// title: its first line is the start of its words, which change as it is
/// written, and a file renamed with every change breaks links to it and
/// upsets sync tools.

/// The name a note with [text] is given for its title, without its
/// extension: the title less what a file name or a `[[link]]` to it cannot
/// hold. Null for a note without a title.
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

/// The name a note without a title is first written under: when, to the
/// minute, `Untitled 2026-12-08 14.32`.
String untitledName(DateTime when) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'Untitled ${when.year}-${two(when.month)}-${two(when.day)} ${two(when.hour)}.${two(when.minute)}';
}

final _untitled = RegExp(r'^Untitled \d{4}-\d{2}-\d{2} \d{2}\.\d{2}( \d+)?$');

/// The name a note with [text] takes when it is first written, at [when]:
/// its title's, or the time's for a note without one.
String firstNameFor(String text, DateTime when) => nameFor(text) ?? untitledName(when);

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

/// Whether the app named the file [name], and so may rename it when its
/// [text]'s title changes: named for that title, perhaps with a number after
/// it, or named for its time while it waits for a title. A file named some
/// other way was named by someone, and keeps it.
bool followsTitle(String name, String text) {
  final stem = stemOf(name);
  final title = nameFor(text);
  return _untitled.hasMatch(stem) || (title != null && _isNamed(stem, title));
}

/// Whether [name] needs no rename for [text]: it is named for the title, or
/// there is no title, and a note is never renamed for its words alone.
bool hasNameFor(String name, String text) {
  final title = nameFor(text);
  return title == null || _isNamed(stemOf(name), title);
}

// Compared whole, so `Groceries 2024` is not taken for a second `Groceries`.
bool _isNamed(String stem, String title) => stem == title || RegExp('^${RegExp.escape(title)} \\d+\$').hasMatch(stem);

/// The names notes had before they were named for their titles:
/// `20261204-120000-0a1b2.txt`.
final legacyName = RegExp(r'^\d{8}-\d{6}-[0-9a-f]{5}\.txt$');
