import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'markdown/markdown.dart';
import 'note_color.dart';

/// One note: its words, and how it was last laid out on the screen.
///
/// The words are the note; they live in a file of their own, named for the
/// title. Everything else here is presentation, kept beside the notes rather
/// than in them, and losing it costs a note its colour and place, never its
/// text.
///
/// Immutable: a repository changes a note by replacing it, so whoever holds
/// one can tell it changed by identity alone.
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

  /// Where the window was, or null where the platform would not say. Plain
  /// Wayland is the usual reason: a client there cannot read its position.
  final Offset? position;

  /// Whether the note had a window when the app last ran, so it gets one back.
  final bool open;

  final DateTime modified;

  bool get isEmpty => text.trim().isEmpty;

  /// The title the note was given, a `# ` heading as its first line, or null
  /// for a note without one.
  String? get heading => markdownHeading(text);

  /// What names the window and the note in the list: its title, or, for a
  /// note without one, its first line with something on it.
  String get title => heading ?? markdownTitle(text) ?? 'Untitled';

  /// This note with some of it replaced. A null [position] keeps the old one;
  /// a note's place is forgotten only by building it afresh.
  Note copyWith({
    String? text,
    NoteColor? color,
    Size? size,
    Offset? position,
    bool? open,
    DateTime? modified,
  }) =>
      Note(
        id: id,
        text: text ?? this.text,
        color: color ?? this.color,
        size: size ?? this.size,
        position: position ?? this.position,
        open: open ?? this.open,
        modified: modified ?? this.modified,
      );
}

/// A new id: sortable by creation time, and safe as a filename everywhere.
String newNoteId([Random? random]) {
  final now = DateTime.now().toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp = '${now.year}${two(now.month)}${two(now.day)}-'
      '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  final suffix = (random ?? Random()).nextInt(1 << 20).toRadixString(16).padLeft(5, '0');
  return '$stamp-$suffix';
}
