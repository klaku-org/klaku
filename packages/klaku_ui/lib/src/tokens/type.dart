/// One type scale style as plain numbers, in plain Dart, so it can be exported
/// for the site and design tools like the colors.
class KTypeSpec {
  const KTypeSpec({
    required this.size,
    required this.weight,
    required this.line,
    this.tracking = 0,
    this.tabular = false,
    this.mono = false,
  });

  /// Font size in logical pixels, before text scaling.
  final double size;

  /// Font weight, 300 to 700.
  final int weight;

  /// Line height in pixels: always a multiple of the baseline.
  final double line;

  /// Letter spacing in pixels.
  final double tracking;

  /// Whether figures are tabular (fixed width), so columns of numbers line up.
  final bool tabular;

  /// Whether to use the monospace font.
  final bool mono;
}

/// The font families: Hanken Grotesk for everything, Geist Mono for code. Both
/// are under the SIL Open Font License, bundled with the design system, and
/// self-hosted on klaku.org.
///
/// {@category Theme}
abstract final class KFaces {
  static const sans = 'Hanken Grotesk';
  static const mono = 'Geist Mono';
}

/// The type scale, by name, in one table.
///
/// Large sizes are light and tightly set: type is the chrome, with a page's
/// title doing a toolbar's job. Small sizes are heavier and looser, to stay
/// legible at the sizes dense interfaces use.
const kTypeScale = {
  // One word or figure that is the whole of a screen's top: a clock.
  'hero': KTypeSpec(size: 112, weight: 300, line: 112, tracking: -5.6),
  // A page's title: the large, light word at the top of a list.
  'display': KTypeSpec(size: 40, weight: 300, line: 44, tracking: -1.4),
  // A sheet's or a panel's title: large and light, as a page's is, a size
  // under it, as what it heads is smaller.
  'heading': KTypeSpec(size: 32, weight: 300, line: 36, tracking: -1.0),
  // A piece of content's title, a note's; a header's title beside its
  // actions.
  'title': KTypeSpec(size: 24, weight: 300, line: 28, tracking: -0.5),
  // A dialog's title, a section's heading.
  'headline': KTypeSpec(size: 20, weight: 600, line: 28, tracking: -0.2),
  // A thing's name in a row over a line about it: a file, a note, an app.
  // Large and light, so the name leads the row.
  'name': KTypeSpec(size: 18, weight: 300, line: 24, tracking: -0.2),
  // Emphasis in a short line: a tile's title, a word that must stand out.
  'strong': KTypeSpec(size: 15, weight: 600, line: 20),
  // Reading text.
  'body': KTypeSpec(size: 15, weight: 400, line: 24),
  // Secondary text: a subtitle, a description.
  'bodySmall': KTypeSpec(size: 13, weight: 400, line: 20),
  // A control's own words: a button, a tab, a command.
  'label': KTypeSpec(size: 14, weight: 500, line: 20),
  // Words chosen or typed in a control: a menu item, a checkbox's label, a
  // field's text. The label's size at the body's weight.
  'item': KTypeSpec(size: 14, weight: 400, line: 20),
  // Small print: a date, a count.
  'caption': KTypeSpec(size: 12, weight: 400, line: 16, tabular: true),
  // The smallest: a command's label under its icon, a section label.
  'micro': KTypeSpec(size: 11, weight: 500, line: 16, tracking: 0.2),
  // Code, a path, a key to press: what is typed exactly.
  'mono': KTypeSpec(size: 13, weight: 400, line: 20, mono: true),
};

/// Prose styles, for text the user wrote, at the size they chose. Each is a
/// multiple of that size plus a weight, so a note keeps its proportions at any
/// text size. Line height is 1.6 times the body size.
const kProseScale = {
  'heading1': (scale: 1.4, weight: 700),
  'heading2': (scale: 1.2, weight: 700),
  'heading3': (scale: 1.05, weight: 700),
  'body': (scale: 1.0, weight: 400),
  'strong': (scale: 1.0, weight: 700),
  // Monospace runs a little large beside Hanken at one size.
  'code': (scale: 0.9, weight: 400),
};

/// How much less large text grows than small text as the system text scale
/// increases: at [kTextScaleDamping]'s upper size and above, a style grows half
/// as much as body text, so headings stay headings and a clock still fits on
/// screen at 200%.
const kTextScaleDamping = (from: 20.0, to: 64.0, least: 0.5);

/// The scale for a style of [size] when the system requests [scale].
double dampedTextScale(double size, double scale) {
  if (scale <= 1) return scale;
  final (:from, :to, :least) = kTextScaleDamping;
  final t = ((size - from) / (to - from)).clamp(0.0, 1.0);
  final growth = 1 - (1 - least) * t;
  return 1 + (scale - 1) * growth;
}
