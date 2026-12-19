/// The colors a note can have, named as stored in the layout file.
///
/// How each looks is up to the UI: each maps to one of the design system's
/// swatches, in light or dark (`ui/core/notes_theme.dart`).
enum NoteColor {
  yellow,
  green,
  pink,
  purple,
  blue,
  gray,
  charcoal;

  /// Parses a color leniently: an unknown name gives the default color, never
  /// an error.
  static NoteColor parse(Object? name) =>
      NoteColor.values.firstWhere((c) => c.name == name, orElse: () => NoteColor.yellow);
}
