import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

/// The type scale, in Hanken Grotesk.
///
/// The large sizes are light and set tight: type is the chrome, as in Metro,
/// a page's title doing what a toolbar would elsewhere. The small sizes are
/// heavier and open, to hold up at the sizes a dense interface uses.
///
/// Styles carry no colour; [DefaultTextStyle] and the components give it.
/// Sizes are before the text scale, which Flutter applies. Every line height
/// is a whole number of [KLayoutGrid.baseline], 4px, so lines set side by
/// side share their baselines.
@immutable
class KTypography {
  const KTypography({
    required this.hero,
    required this.display,
    required this.title,
    required this.headline,
    required this.strong,
    required this.body,
    required this.bodySmall,
    required this.label,
    required this.caption,
    required this.micro,
  });

  static const family = 'Hanken Grotesk';
  static const package = 'klaku_ui';

  static const _base = TextStyle(
    fontFamily: family,
    package: package,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static final standard = KTypography(
    hero: _base.copyWith(fontSize: 112, fontWeight: FontWeight.w300, letterSpacing: -5.6, height: 112 / 112),
    display: _base.copyWith(fontSize: 40, fontWeight: FontWeight.w300, letterSpacing: -1.4, height: 44 / 40),
    title: _base.copyWith(fontSize: 24, fontWeight: FontWeight.w300, letterSpacing: -0.5, height: 28 / 24),
    headline: _base.copyWith(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.2, height: 28 / 20),
    strong: _base.copyWith(fontSize: 15, fontWeight: FontWeight.w600, height: 20 / 15),
    body: _base.copyWith(fontSize: 15, fontWeight: FontWeight.w400, height: 24 / 15),
    bodySmall: _base.copyWith(fontSize: 13, fontWeight: FontWeight.w400, height: 20 / 13),
    label: _base.copyWith(fontSize: 14, fontWeight: FontWeight.w500, height: 20 / 14),
    caption: _base.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 16 / 12,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
    micro: _base.copyWith(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.2, height: 16 / 11),
  );

  /// The largest, one word or figure that is the whole of a screen's top:
  /// the time on a start screen. Light and set solid, as Metro set its
  /// clock.
  final TextStyle hero;

  /// A page's title: the large, light word at the top of a list or a screen.
  final TextStyle display;

  /// A piece of content's title, a note's, a document's; and a header's
  /// title beside its actions. Metro's title level: WinJS's `win-type-title`
  /// is 24px at weight 300, light like every Metro heading.
  final TextStyle title;

  /// A dialog's title, a section's heading.
  final TextStyle headline;

  /// A list row's title; emphasis in a short line.
  final TextStyle strong;

  /// Reading text.
  final TextStyle body;

  /// Secondary text: a subtitle, a description.
  final TextStyle bodySmall;

  /// A control's words: a button, a menu item, a field.
  final TextStyle label;

  /// Small print: a date, a count. Figures are tabular, so a column of them
  /// lines up.
  final TextStyle caption;

  /// The smallest: a command's label under its icon, a section label.
  final TextStyle micro;

  static KTypography lerp(KTypography a, KTypography b, double t) {
    TextStyle s(TextStyle x, TextStyle y) => TextStyle.lerp(x, y, t)!;
    return KTypography(
      hero: s(a.hero, b.hero),
      display: s(a.display, b.display),
      title: s(a.title, b.title),
      headline: s(a.headline, b.headline),
      strong: s(a.strong, b.strong),
      body: s(a.body, b.body),
      bodySmall: s(a.bodySmall, b.bodySmall),
      label: s(a.label, b.label),
      caption: s(a.caption, b.caption),
      micro: s(a.micro, b.micro),
    );
  }

  List<TextStyle> get _all => [hero, display, title, headline, strong, body, bodySmall, label, caption, micro];

  @override
  bool operator ==(Object other) => other is KTypography && listEquals(other._all, _all);

  @override
  int get hashCode => Object.hashAll(_all);
}
