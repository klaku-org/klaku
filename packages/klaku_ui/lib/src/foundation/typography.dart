import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../tokens/type.dart';

export '../tokens/type.dart' show KFaces;

/// The type scale ([kTypeScale]) as text styles: Hanken Grotesk, and Geist Mono
/// for [mono].
///
/// Styles carry no color; [DefaultTextStyle] and the components set it. Sizes
/// are before text scaling, which [KTextScaler] applies, with the largest sizes
/// growing least. Every line height is a multiple of the 4px baseline, so lines
/// side by side share baselines.
///
/// {@category Theme}
@immutable
class KTypography {
  const KTypography._(this._styles);

  static const package = 'klaku_ui';

  static TextStyle _style(KTypeSpec s) => TextStyle(
    fontFamily: s.mono ? KFaces.mono : KFaces.sans,
    package: package,
    fontSize: s.size,
    fontWeight: FontWeight.values[s.weight ~/ 100 - 1],
    // The monospace face is one variable font; its weight is an axis.
    fontVariations: s.mono ? [FontVariation.weight(s.weight.toDouble())] : null,
    letterSpacing: s.tracking == 0 ? null : s.tracking,
    height: s.line / s.size,
    leadingDistribution: TextLeadingDistribution.even,
    fontFeatures: s.tabular || s.mono ? const [FontFeature.tabularFigures()] : null,
  );

  static final standard = KTypography._({for (final MapEntry(:key, :value) in kTypeScale.entries) key: _style(value)});

  final Map<String, TextStyle> _styles;

  /// The largest style, for a single word or number that fills the top of a
  /// screen, such as the time on a home screen. Light weight and tight leading.
  TextStyle get hero => _styles['hero']!;

  /// A page title: the large, light word at the top of a list or screen.
  TextStyle get display => _styles['display']!;

  /// A sheet or panel title: large and light, one step below a page title.
  TextStyle get heading => _styles['heading']!;

  /// The title of a piece of content (a note, a document), and a header's title
  /// next to its actions.
  TextStyle get title => _styles['title']!;

  /// A dialog title or a section heading.
  TextStyle get headline => _styles['headline']!;

  /// An item's name in a row above a detail line, large and light so it leads
  /// the row: a file, a note, an app.
  TextStyle get name => _styles['name']!;

  /// Emphasis in a short line: a tile's title, a word that must stand out.
  TextStyle get strong => _styles['strong']!;

  /// Body text.
  TextStyle get body => _styles['body']!;

  /// Secondary text: a subtitle, a description.
  TextStyle get bodySmall => _styles['bodySmall']!;

  /// A control's own text: a button, a tab, a command.
  TextStyle get label => _styles['label']!;

  /// Text selected or typed in a control: a menu item, a checkbox label, a
  /// field's text.
  TextStyle get item => _styles['item']!;

  /// Small print: a date, a count. Uses tabular figures, so columns of numbers
  /// line up.
  TextStyle get caption => _styles['caption']!;

  /// The smallest style: a command's label under its icon, a section label.
  TextStyle get micro => _styles['micro']!;

  /// Monospace, for text that must be typed exactly: code, a path, a key.
  TextStyle get mono => _styles['mono']!;

  /// Prose styles at [size], for text the user wrote, at the size they chose.
  KProse prose(double size) => KProse._(size);

  static KTypography lerp(KTypography a, KTypography b, double t) => identical(a, b)
      ? a
      : KTypography._({for (final key in a._styles.keys) key: TextStyle.lerp(a._styles[key], b._styles[key], t)!});

  @override
  bool operator ==(Object other) =>
      other is KTypography && listEquals(other._styles.values.toList(), _styles.values.toList());

  @override
  int get hashCode => Object.hashAll(_styles.values);
}

/// Prose at one size ([kProseScale]): headings, body, strong and code in
/// proportion to it, so a note keeps its shape at any text size. Colors come
/// from the theme's roles: quotes and completed tasks use [KColors.inkMuted],
/// markup [KColors.inkFaint], links are underlined in [KColors.ruleStrong], and
/// code sits on [KColors.surfaceSunken].
///
/// {@category Theme}
@immutable
class KProse {
  const KProse._(this.size);

  /// The body text size.
  final double size;

  TextStyle _at(String name, {bool mono = false}) {
    final (:scale, :weight) = kProseScale[name]!;
    return TextStyle(
      fontFamily: mono ? KFaces.mono : KFaces.sans,
      package: KTypography.package,
      fontSize: size * scale,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      fontVariations: mono ? [FontVariation.weight(weight.toDouble())] : null,
    );
  }

  TextStyle get heading1 => _at('heading1');
  TextStyle get heading2 => _at('heading2');
  TextStyle get heading3 => _at('heading3');
  TextStyle get body => _at('body').copyWith(height: 1.6);
  TextStyle get strong => _at('strong');

  /// Inline or block code, in Geist Mono.
  TextStyle get code => _at('code', mono: true);

  @override
  bool operator ==(Object other) => other is KProse && other.size == size;

  @override
  int get hashCode => size.hashCode;
}

/// The system text scale, with large text growing less than small text
/// ([dampedTextScale]): at 200%, body text doubles, a heading grows half as
/// much, and a clock still fits on screen. Below 100% the system scale applies
/// unchanged.
///
/// {@category Theme}
@immutable
class KTextScaler extends TextScaler {
  const KTextScaler(this.system);

  /// The scale the system requests.
  final TextScaler system;

  @override
  double scale(double fontSize) => fontSize * dampedTextScale(fontSize, system.scale(14) / 14);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => system.scale(14) / 14;

  @override
  bool operator ==(Object other) => other is KTextScaler && other.system == system;

  @override
  int get hashCode => system.hashCode;
}
