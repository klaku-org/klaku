import 'package:flutter/foundation.dart';

import 'note_color.dart';

/// What the app is set to, as the settings window sets it.
///
/// Whether it starts at login is not here: that is whether its autostart
/// entry exists, which the desktop reads, not this.
@immutable
class Settings {
  const Settings({this.notesDir, this.defaultColor = NoteColor.yellow, this.textSize = TextSize.normal});

  /// The folder the notes are in, or null for `~/Notes`.
  final String? notesDir;

  /// The colour a new note starts in.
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

/// How large text is drawn, in notes and the list alike.
enum TextSize {
  small('Small', 0.9),
  normal('Default', 1),
  large('Large', 1.15),
  larger('Larger', 1.3);

  const TextSize(this.label, this.scale);

  final String label;

  /// Against the size text is designed at.
  final double scale;

  /// Read leniently: a size this version does not know is the default.
  static TextSize parse(Object? name) => values.firstWhere((s) => s.name == name, orElse: () => normal);
}
