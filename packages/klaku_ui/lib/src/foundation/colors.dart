import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../tokens/oklch.dart';
import '../tokens/scheme.dart';

export '../tokens/scheme.dart' show KContrast, KRole, KSwatchName, KToneSpec;

/// A color scheme: light or dark, normal or high contrast, with an accent. The
/// source of all theme colors: the page's [colors], the [swatches], and the
/// colors for any tone a subtree is set on.
///
/// Colors aren't hard-coded but computed (`tokens/scheme.dart`) in OKLCH:
/// backgrounds from a lightness, and everything drawn on them from the contrast
/// it must reach. So a scheme keeps its contrast whatever the accent and
/// whatever the background.
///
/// {@category Theme}
@immutable
class KScheme {
  const KScheme({this.brightness = Brightness.light, this.contrast = KContrast.normal, this.accent});

  static const light = KScheme();
  static const dark = KScheme(brightness: Brightness.dark);

  final Brightness brightness;
  final KContrast contrast;

  /// The accent color, typically the user's system accent. Klaku blue when
  /// null.
  final Color? accent;

  KBrightness get _b => brightness == Brightness.light ? KBrightness.light : KBrightness.dark;

  KHue get _accent => accent == null ? KHues.accent : KHue.fromSeed(Rgb(accent!.toARGB32()));

  /// The page's colors.
  KColors get colors => colorsFor(KToneSpec.page(_b));

  /// The colors for a subtree set on [tone].
  KColors colorsFor(KToneSpec tone) => _cache.putIfAbsent((this, tone), () {
    final roles = resolveRoles(brightness: _b, contrast: contrast, tone: tone, accent: _accent);
    return KColors._(tone.isDark ? Brightness.dark : Brightness.light, [
      for (final role in KRole.values) Color(roles[role]!.argb),
    ]);
  });

  /// The page tone in this scheme.
  KToneSpec get page => KToneSpec.page(_b);

  /// The page's sunken background as a tone, for wells.
  KToneSpec get sunken {
    final (_, down, _) = KGrounds.offsets(dark: page.isDark);
    return KToneSpec(hue: page.hue, ground: page.ground + down);
  }

  /// The page's raised background as a tone, for panels.
  KToneSpec get raised {
    final (up, _, _) = KGrounds.offsets(dark: page.isDark);
    return KToneSpec(hue: page.hue, ground: (page.ground + up).clamp(0, 1));
  }

  /// A swatch's paper as a tone.
  KToneSpec swatchTone(KSwatchName name) => KToneSpec.swatch(name, _b);

  /// The opposite brightness's page as a tone, for tooltip backgrounds.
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

/// Interface colors by purpose ([KRole]), computed for one background: the
/// page, or a tone set on it. Components take their colors from here and
/// nowhere else.
///
/// {@category Theme}
@immutable
class KColors {
  const KColors._(this.brightness, this._values);

  /// The default scheme's light and dark page colors.
  static final light = KScheme.light.colors;
  static final dark = KScheme.dark.colors;

  /// Whether the background is light or dark, which decides the direction text
  /// contrast runs.
  final Brightness brightness;

  final List<Color> _values;

  Color operator [](KRole role) => _values[role.index];

  /// Behind everything: a window, a page.
  Color get background => this[KRole.background];

  /// Recessed into the background: a field, a well.
  Color get surfaceSunken => this[KRole.surfaceSunken];

  /// Above the background: a menu, a dialog.
  Color get surfaceRaised => this[KRole.surfaceRaised];

  /// Darker than the background: what list items sit on, so the space below the
  /// last item reads as background rather than an empty page.
  Color get canvas => this[KRole.canvas];

  /// Text and icons.
  Color get ink => this[KRole.ink];

  /// Secondary text: a subtitle, a date, a placeholder.
  Color get inkMuted => this[KRole.inkMuted];

  /// Content not meant to be read: disabled controls, decoration. Deliberately
  /// fails 4.5:1, so it must never be the only color of important text.
  Color get inkFaint => this[KRole.inkFaint];

  /// A hairline divider.
  Color get rule => this[KRole.rule];

  /// A control's border: a field, a checkbox, a switch.
  Color get ruleStrong => this[KRole.ruleStrong];

  /// The fill for primary or selected things: a primary button, a checked box.
  Color get accent => this[KRole.accent];

  /// Text and icons on [accent].
  Color get onAccent => this[KRole.onAccent];

  /// The accent as text or an icon on the background: a link, a selected tab's
  /// label.
  Color get accentInk => this[KRole.accentInk];

  /// Behind selected content: a selected row.
  Color get accentSubtle => this[KRole.accentSubtle];

  /// The fill for destructive actions: a delete button.
  Color get danger => this[KRole.danger];

  /// Text and icons on [danger].
  Color get onDanger => this[KRole.onDanger];

  /// Danger as text on the background: an error, a delete menu item.
  Color get dangerInk => this[KRole.dangerInk];

  /// Behind an error message.
  Color get dangerSubtle => this[KRole.dangerSubtle];

  /// The keyboard focus ring.
  Color get focus => this[KRole.focus];

  /// Behind selected text.
  Color get selection => this[KRole.selection];

  /// Over the app behind a dialog.
  Color get scrim => this[KRole.scrim];

  /// A surface in the opposite brightness: a tooltip.
  Color get inverse => this[KRole.inverse];

  /// Text on [inverse].
  Color get onInverse => this[KRole.onInverse];

  /// The overlay on a hovered or pressed control, in the color of the content
  /// drawn on it ([on]), so it shows on any fill.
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

/// A swatch as a surface: [paper] to fill with, [ink] to write on it, [mark]
/// for small accents, and [colors], every role computed on its paper, for a
/// subtree set on it.
///
/// {@category Theme}
@immutable
class KSwatch {
  const KSwatch._(this.name, this.colors, this.mark);

  final KSwatchName name;

  /// Every role computed on this swatch's paper, for a subtree set on it.
  final KColors colors;

  /// The color for marking rather than filling: a strip along a row, a dot.
  /// Paper is too pale to show at that size, and ink too dark to read as the
  /// color. Decoration only: never the only thing that tells two items apart.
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

/// Every swatch for one scheme. Muted, so a page of them is calm. In dark mode
/// they're deep and tinted with light ink, except [KSwatchName.graphite], the
/// one dark swatch in light mode, which turns light.
///
/// {@category Theme}
@immutable
class KSwatches {
  const KSwatches._(this._byName);

  static final light = KScheme.light.swatches;
  static final dark = KScheme.dark.swatches;

  final Map<KSwatchName, KSwatch> _byName;

  KSwatch operator [](KSwatchName name) => _byName[name]!;

  /// All swatches in [KSwatchName] order, as a picker shows them.
  List<KSwatch> get all => [for (final name in KSwatchName.values) this[name]];

  static KSwatches lerp(KSwatches a, KSwatches b, double t) => identical(a, b)
      ? a
      : KSwatches._({for (final name in KSwatchName.values) name: KSwatch.lerp(a[name], b[name], t)});

  @override
  bool operator ==(Object other) => other is KSwatches && KSwatchName.values.every((n) => other[n] == this[n]);

  @override
  int get hashCode => Object.hashAll(all);
}
