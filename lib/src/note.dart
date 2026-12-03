import 'dart:math';
import 'dart:ui';

import 'palette.dart';

/// One note: its words, and how it was last laid out on the screen.
///
/// The words are the note; they live in a `.txt` of their own. Everything else
/// here is presentation, kept beside the notes rather than in them, and losing
/// it costs a note its colour and place, never its text.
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
  String text;
  NoteColor color;
  Size size;

  /// Where the window was, or null where the platform would not say. Plain
  /// Wayland is the usual reason: a client there cannot read its position.
  Offset? position;

  /// Whether the note had a window when the app last ran, so it gets one back.
  bool open;

  DateTime modified;

  bool get isEmpty => text.trim().isEmpty;

  /// The first line with something on it, which names the window and the note
  /// in the list.
  String get title {
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return 'Sticky note';
  }

  Map<String, Object?> layoutToJson() => {
        'color': color.name,
        'open': open,
        'width': size.width,
        'height': size.height,
        if (position != null) 'x': position!.dx,
        if (position != null) 'y': position!.dy,
      };

  /// Applies a saved layout. Anything missing or malformed keeps the default.
  void applyLayout(Map<String, Object?> json) {
    color = NoteColor.parse(json['color']);
    open = json['open'] == true;
    final w = json['width'], h = json['height'];
    if (w is num && h is num && w > 0 && h > 0) size = Size(w.toDouble(), h.toDouble());
    final x = json['x'], y = json['y'];
    position = (x is num && y is num) ? Offset(x.toDouble(), y.toDouble()) : null;
  }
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
