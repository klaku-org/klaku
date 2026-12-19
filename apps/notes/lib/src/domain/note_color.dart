import 'package:klaku_ui/klaku_ui.dart' show KSwatchName;

/// The colors a note can have, each one of the design system's swatches.
///
/// A note's color is its tile's color in Klaku Files, kept in the notes
/// folder's layout as the swatch's name. How each swatch looks, in light or
/// dark, is up to the UI (`ui/core/notes_theme.dart`).
enum NoteColor {
  yellow(KSwatchName.butter),
  green(KSwatchName.sage),
  pink(KSwatchName.rose),
  purple(KSwatchName.lilac),
  blue(KSwatchName.sky),
  gray(KSwatchName.stone),
  charcoal(KSwatchName.graphite);

  const NoteColor(this.swatchName);

  /// The design system's swatch for this color.
  final KSwatchName swatchName;

  /// The color whose swatch is [swatch], or the default color when null.
  static NoteColor ofSwatch(KSwatchName? swatch) =>
      values.firstWhere((c) => c.swatchName == swatch, orElse: () => NoteColor.yellow);

  /// Parses a color leniently: an unknown name gives the default color, never
  /// an error.
  static NoteColor parse(Object? name) =>
      NoteColor.values.firstWhere((c) => c.name == name, orElse: () => NoteColor.yellow);
}
