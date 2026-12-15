import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../tokens/type.dart';

export '../tokens/type.dart' show KFaces;

/// The type scale ([kTypeScale]), as styles: Hanken Grotesk, and Geist Mono
/// for [mono].
///
/// Styles carry no colour; [DefaultTextStyle] and the components give it.
/// Sizes are before the text scale, which [KTextScaler] applies, the
/// largest growing least. Every line height is a whole number of the 4px
/// baseline, so lines set side by side share their baselines.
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

  /// The largest, one word or figure that is the whole of a screen's top:
  /// the time on a start screen. Light and set solid, as Metro set its
  /// clock.
  TextStyle get hero => _styles['hero']!;

  /// A page's title: the large, light word at the top of a list or a screen.
  TextStyle get display => _styles['display']!;

  /// A sheet's or a panel's title: large and light, a size under a page's.
  TextStyle get heading => _styles['heading']!;

  /// A piece of content's title, a note's, a document's; and a header's
  /// title beside its actions.
  TextStyle get title => _styles['title']!;

  /// A dialog's title, a section's heading.
  TextStyle get headline => _styles['headline']!;

  /// A thing's name in a row over a line about it, large and light, as
  /// Metro set a list: a file's, a note's, an app's.
  TextStyle get name => _styles['name']!;

  /// Emphasis in a short line: a tile's title, a word that must stand out.
  TextStyle get strong => _styles['strong']!;

  /// Reading text.
  TextStyle get body => _styles['body']!;

  /// Secondary text: a subtitle, a description.
  TextStyle get bodySmall => _styles['bodySmall']!;

  /// A control's own words: a button, a tab, a command.
  TextStyle get label => _styles['label']!;

  /// Words chosen or typed in a control: a menu item, a checkbox's label, a
  /// field's text.
  TextStyle get item => _styles['item']!;

  /// Small print: a date, a count. Figures are tabular, so a column of them
  /// lines up.
  TextStyle get caption => _styles['caption']!;

  /// The smallest: a command's label under its icon, a section label.
  TextStyle get micro => _styles['micro']!;

  /// Code, a path, a key to press: what is typed exactly.
  TextStyle get mono => _styles['mono']!;

  /// Prose set at [size]: what a person wrote, at the size they chose.
  KProse prose(double size) => KProse._(size);

  static KTypography lerp(KTypography a, KTypography b, double t) =>
      identical(a, b) ? a : KTypography._({for (final key in a._styles.keys) key: TextStyle.lerp(a._styles[key], b._styles[key], t)!});

  @override
  bool operator ==(Object other) => other is KTypography && listEquals(other._styles.values.toList(), _styles.values.toList());

  @override
  int get hashCode => Object.hashAll(_styles.values);
}

/// Prose at one size ([kProseScale]): headings, body, strong and code in
/// proportion to it, so a note at any text size keeps its shape. Colours
/// are the theme's roles: quotes and done tasks [KColors.inkMuted], markup
/// [KColors.inkFaint], links underlined in [KColors.ruleStrong], code on
/// [KColors.surfaceSunken].
@immutable
class KProse {
  const KProse._(this.size);

  /// The body's size.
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

  /// Code in a line or a block, in Geist Mono.
  TextStyle get code => _at('code', mono: true);

  @override
  bool operator ==(Object other) => other is KProse && other.size == size;

  @override
  int get hashCode => size.hashCode;
}

/// The system's text scale, with large type growing less than small
/// ([dampedTextScale]): at 200%, body text doubles, a heading grows by half
/// as much, and a clock stays on the screen. Below 100% it is the system's.
@immutable
class KTextScaler extends TextScaler {
  const KTextScaler(this.system);

  /// The scale the system asks for.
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
