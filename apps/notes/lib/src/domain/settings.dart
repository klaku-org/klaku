import 'package:flutter/foundation.dart';

import 'note_color.dart';

/// The app's settings, as set in the settings window.
///
/// Starting at login isn't stored here: it's whether the autostart entry
/// exists, which the desktop reads directly.
@immutable
class Settings {
  const Settings({this.notesDir, this.defaultColor = NoteColor.yellow, this.textSize = TextSize.normal});

  /// The notes folder, or null for `~/Notes`.
  final String? notesDir;

  /// The color new notes start with.
  final NoteColor defaultColor;

  final TextSize textSize;

  Settings copyWith({String? notesDir, NoteColor? defaultColor, TextSize? textSize}) => Settings(
    notesDir: notesDir ?? this.notesDir,
    defaultColor: defaultColor ?? this.defaultColor,
    textSize: textSize ?? this.textSize,
  );

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.notesDir == notesDir &&
      other.defaultColor == defaultColor &&
      other.textSize == textSize;

  @override
  int get hashCode => Object.hash(notesDir, defaultColor, textSize);
}

/// The text size, in notes and the list alike.
enum TextSize {
  small('Small', 0.9),
  normal('Default', 1),
  large('Large', 1.15),
  larger('Larger', 1.3);

  const TextSize(this.label, this.scale);

  final String label;

  /// The scale factor relative to the designed text size.
  final double scale;

  /// Parses a size leniently: an unknown name gives the default.
  static TextSize parse(Object? name) => values.firstWhere((s) => s.name == name, orElse: () => normal);
}
