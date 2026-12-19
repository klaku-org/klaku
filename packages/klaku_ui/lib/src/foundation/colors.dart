import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../tokens/oklch.dart';
import '../tokens/scheme.dart';

export '../tokens/scheme.dart' show KContrast, KRole, KSwatchName, KToneSpec;

/// A scheme: light or dark, at normal or high contrast, with an accent.
/// Everything a theme's colours come from: the page's [colors], the
/// [swatches], and the colours of any tone a subtree is set on.
///
/// Colours are not written down here but worked out (`tokens/scheme.dart`):
/// grounds by lightness, and everything drawn on them by the contrast it
/// must reach, in OKLCH. So a scheme holds its contrast whatever its accent,
/// and on whatever ground.
@immutable
class KScheme {
  const KScheme({this.brightness = Brightness.light, this.contrast = KContrast.normal, this.accent});

  static const light = KScheme();
  static const dark = KScheme(brightness: Brightness.dark);

  final Brightness brightness;
  final KContrast contrast;

  /// The accent, as one colour: the person's, from the system. Klaku blue
  /// when null.
  final Color? accent;

  KBrightness get _b => brightness == Brightness.light ? KBrightness.light : KBrightness.dark;

  KHue get _accent => accent == null ? KHues.accent : KHue.fromSeed(Rgb(accent!.toARGB32()));

  /// The page's colours.
  KColors get colors => colorsFor(KToneSpec.page(_b));

  /// The colours of a subtree set on [tone].
  KColors colorsFor(KToneSpec tone) => _cache.putIfAbsent((this, tone), () {
    final roles = resolveRoles(brightness: _b, contrast: contrast, tone: tone, accent: _accent);
    return KColors._(tone.isDark ? Brightness.dark : Brightness.light, [
      for (final role in KRole.values) Color(roles[role]!.argb),
    ]);
  });

  /// The page's tone in this scheme.
  KToneSpec get page => KToneSpec.page(_b);

  /// The page's sunken ground, as a tone: a well.
  KToneSpec get sunken {
    final (_, down, _) = KGrounds.offsets(dark: page.isDark);
    return KToneSpec(hue: page.hue, ground: page.ground + down);
  }

  /// The page's raised ground, as a tone: a panel.
  KToneSpec get raised {
    final (up, _, _) = KGrounds.offsets(dark: page.isDark);
    return KToneSpec(hue: page.hue, ground: (page.ground + up).clamp(0, 1));
  }

  /// A swatch's paper, as a tone.
  KToneSpec swatchTone(KSwatchName name) => KToneSpec.swatch(name, _b);

  /// The opposite brightness's page, as a tone: a tooltip's ground.
  KToneSpec get inverse => KToneSpec.page(_b == KBrightness.light ? KBrightness.dark : KBrightness.light);

  KSwatches get swatches => _swatches.putIfAbsent(this, () {
    final page = Rgb(colors.background.toARGB32());
    return KSwatches._({
      for (final name in KSwatchName.values)
        name: KSwatch._(name, colorsFor(swatchTone(name)), Color(resolveMark(name, _b, contrast, page).argb)),
    });
  });

  static final _cache = <(KScheme, KToneSpec), KColors>{};
  static final _swatches = <KScheme, KSwatches>{};

  @override
  bool operator ==(Object other) =>
      other is KScheme && other.brightness == brightness && other.contrast == contrast && other.accent == accent;

  @override
  int get hashCode => Object.hash(brightness, contrast, accent);

  @override
  String toString() => 'KScheme(${brightness.name}, ${contrast.name}${accent == null ? '' : ', accent $accent'})';
}

/// The colours of an interface by what they are for ([KRole]), worked out
/// for one ground: the page, or a tone set on it. Components take their
/// colours from here and from nowhere else.
@immutable
class KColors {
  const KColors._(this.brightness, this._values);

  /// The light page, and the dark, of the default scheme.
  static final light = KScheme.light.colors;
  static final dark = KScheme.dark.colors;

  /// Whether the ground is light or dark: which way text runs on it.
  final Brightness brightness;

  final List<Color> _values;

  Color operator [](KRole role) => _values[role.index];

  /// Behind everything: a window, a page.
  Color get background => this[KRole.background];

  /// Set into the background: a field, a well.
  Color get surfaceSunken => this[KRole.surfaceSunken];

  /// Over the background: a menu, a dialog.
  Color get surfaceRaised => this[KRole.surfaceRaised];

  /// Deeper than the background: the ground a list's items lie on, so the
  /// room below the last of them reads as ground and not as a page left
  /// blank.
  Color get canvas => this[KRole.canvas];

  /// Text and icons.
  Color get ink => this[KRole.ink];

  /// Secondary text: a subtitle, a date, a placeholder.
  Color get inkMuted => this[KRole.inkMuted];

  /// What is not to be read: disabled controls, decoration. Fails 4.5:1 on
  /// purpose, so it is never the only colour of text that matters.
  Color get inkFaint => this[KRole.inkFaint];

  /// A hairline between things.
  Color get rule => this[KRole.rule];

  /// The edge of a control: a field, a checkbox, a switch.
  Color get ruleStrong => this[KRole.ruleStrong];

  /// The fill of what is primary or on: a primary button, a ticked box.
  Color get accent => this[KRole.accent];

  /// Text and icons on [accent].
  Color get onAccent => this[KRole.onAccent];

  /// The accent as text or an icon on the background: a link, a selected
  /// tab's label.
  Color get accentInk => this[KRole.accentInk];

  /// Behind what is selected: a selected row.
  Color get accentSubtle => this[KRole.accentSubtle];

  /// The fill of what destroys: a delete button.
  Color get danger => this[KRole.danger];

  /// Text and icons on [danger].
  Color get onDanger => this[KRole.onDanger];

  /// Danger as text on the background: an error, a delete menu item.
  Color get dangerInk => this[KRole.dangerInk];

  /// Behind a message about something gone wrong.
  Color get dangerSubtle => this[KRole.dangerSubtle];

  /// The ring around what has keyboard focus.
  Color get focus => this[KRole.focus];

  /// Behind selected text.
  Color get selection => this[KRole.selection];

  /// Over the app behind a dialog.
  Color get scrim => this[KRole.scrim];

  /// A surface in the opposite brightness: a tooltip.
  Color get inverse => this[KRole.inverse];

  /// Text on [inverse].
  Color get onInverse => this[KRole.onInverse];

  /// The wash over a control that is hovered or pressed, in the colour of
  /// what is drawn on it, so it reads on any fill.
  Color stateLayer(Set<WidgetState> states, {required Color on}) {
    if (states.contains(WidgetState.disabled)) return const Color(0x00000000);
    if (states.contains(WidgetState.pressed)) return on.withValues(alpha: 0.12);
    if (states.contains(WidgetState.hovered)) return on.withValues(alpha: 0.07);
    return on.withValues(alpha: 0);
  }

  static KColors lerp(KColors a, KColors b, double t) {
    if (identical(a, b)) return a;
    return KColors._(t < 0.5 ? a.brightness : b.brightness, [
      for (var i = 0; i < KRole.values.length; i++) Color.lerp(a._values[i], b._values[i], t)!,
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is KColors && other.brightness == brightness && listEquals(other._values, _values);

  @override
  int get hashCode => Object.hash(brightness, Object.hashAll(_values));
}

/// A swatch as a surface: [paper] to fill with, [ink] to write on it,
/// [mark] where it is small; and [colors], every role worked out on its
/// paper, for a subtree set on it.
@immutable
class KSwatch {
  const KSwatch._(this.name, this.colors, this.mark);

  final KSwatchName name;

  /// Every role on this swatch's paper: what a subtree set on it draws by.
  final KColors colors;

  /// The colour where it marks something rather than fills it: a strip
  /// along a row, a dot. Paper is too pale to show at that size; ink too
  /// dark to read as the colour. Decoration only: never the one thing that
  /// tells two items apart.
  final Color mark;

  Color get paper => colors.background;
  Color get ink => colors.ink;

  /// Secondary text on [paper].
  Color get inkMuted => colors.inkMuted;

  /// A hairline on [paper].
  Color get rule => colors.rule;

  static KSwatch lerp(KSwatch a, KSwatch b, double t) => identical(a, b)
      ? a
      : KSwatch._(t < 0.5 ? a.name : b.name, KColors.lerp(a.colors, b.colors, t), Color.lerp(a.mark, b.mark, t)!);

  @override
  bool operator ==(Object other) =>
      other is KSwatch && other.name == name && other.colors == colors && other.mark == mark;

  @override
  int get hashCode => Object.hash(name, colors, mark);
}

/// Every swatch, for one scheme. Muted, so a page of them is calm; in the
/// dark, deep and tinted with light ink, except [KSwatchName.graphite], the
/// one dark swatch in the light, which turns light.
@immutable
class KSwatches {
  const KSwatches._(this._byName);

  static final light = KScheme.light.swatches;
  static final dark = KScheme.dark.swatches;

  final Map<KSwatchName, KSwatch> _byName;

  KSwatch operator [](KSwatchName name) => _byName[name]!;

  /// In [KSwatchName] order, as a picker shows them.
  List<KSwatch> get all => [for (final name in KSwatchName.values) this[name]];

  static KSwatches lerp(KSwatches a, KSwatches b, double t) => identical(a, b)
      ? a
      : KSwatches._({for (final name in KSwatchName.values) name: KSwatch.lerp(a[name], b[name], t)});

  @override
  bool operator ==(Object other) => other is KSwatches && KSwatchName.values.every((n) => other[n] == this[n]);

  @override
  int get hashCode => Object.hashAll(all);
}
