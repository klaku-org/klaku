import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'markdown/markdown.dart';
import 'note_color.dart';

/// One note: its text, and how it was last laid out on screen.
///
/// The text is the note, stored in its own file named after the title.
/// Everything else here is presentation, stored separately from the notes, so
/// losing it costs a note its color and position, never its text.
///
/// Immutable: a repository changes a note by replacing it, so holders can
/// detect changes by identity alone.
@immutable
class Note {
  Note({
    required this.id,
    this.text = '',
    this.color = NoteColor.yellow,
    this.size = defaultSize,
    this.position,
    this.open = false,
    DateTime? modified,
  }) : modified = modified ?? DateTime.now();

  static const defaultSize = Size(320, 320);

  final String id;
  final String text;
  final NoteColor color;
  final Size size;

  /// The window position, or null if the platform didn't report it, usually
  /// because of plain Wayland, where clients can't read their position.
  final Offset? position;

  /// Whether the note had an open window when the app last ran, so it reopens.
  final bool open;

  final DateTime modified;

  bool get isEmpty => text.trim().isEmpty;

  /// The note's title (a level-1 `# ` heading on its first line), or null if it
  /// has none.
  String? get heading => markdownHeading(text);

  /// The name shown on the window and in the list: the title, or for a note
  /// without one, its first non-empty line.
  String get title => heading ?? markdownTitle(text) ?? 'Untitled';

  /// A copy with some fields replaced. A null [position] keeps the existing
  /// one; a note's position can only be cleared by constructing a new note.
  Note copyWith({String? text, NoteColor? color, Size? size, Offset? position, bool? open, DateTime? modified}) => Note(
    id: id,
    text: text ?? this.text,
    color: color ?? this.color,
    size: size ?? this.size,
    position: position ?? this.position,
    open: open ?? this.open,
    modified: modified ?? this.modified,
  );
}

/// Generates a new id, sortable by creation time and safe as a file name on
/// every platform.
String newNoteId([Random? random]) {
  final now = DateTime.now().toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp =
      '${now.year}${two(now.month)}${two(now.day)}-'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  final suffix = (random ?? Random()).nextInt(1 << 20).toRadixString(16).padLeft(5, '0');
  return '$stamp-$suffix';
}
