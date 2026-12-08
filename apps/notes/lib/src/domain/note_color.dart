/// The colours a note can be, by the names kept in the notes' layout file.
///
/// What each looks like is the interface's business: each is one of the
/// design system's swatches, light or dark (`ui/core/notes_theme.dart`).
enum NoteColor {
  yellow,
  green,
  pink,
  purple,
  blue,
  gray,
  charcoal;

  /// Read leniently: a colour this version does not know is the default
  /// colour, never an error.
  static NoteColor parse(Object? name) =>
      NoteColor.values.firstWhere((c) => c.name == name, orElse: () => NoteColor.yellow);
}
