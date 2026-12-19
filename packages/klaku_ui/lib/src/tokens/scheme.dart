import 'dart:math' as math;

import 'oklch.dart';

/// Light or dark: which way a scheme's page runs.
enum KBrightness { light, dark }

/// How far apart a scheme holds what is drawn from what it is drawn on.
/// [high] is for people who need more, as the system tells (the XDG
/// portal's `contrast`, Android's high-contrast text).
enum KContrast { normal, high }

/// The swatches: seven colours for things a person colours themselves, such
/// as a note, a tag or a calendar. Not for the interface.
enum KSwatchName { butter, sage, rose, lilac, sky, stone, graphite }

/// What a colour is for: the roles every component draws by, and nothing
/// else. Each is worked out for each tone, so a role means the same on the
/// page, on a sunken well and on a yellow note.
enum KRole {
  /// Behind everything here: the page, or the tone's own ground.
  background,

  /// Set into the background: a field, a well, a key.
  surfaceSunken,

  /// Over the background: a menu, a dialog.
  surfaceRaised,

  /// Deeper than the background: the ground a list of tiles lies on.
  canvas,

  /// Text and icons.
  ink,

  /// Secondary text: a subtitle, a date, a placeholder. 4.5:1 on every
  /// ground of its tone (7:1 at high contrast).
  inkMuted,

  /// What is not to be read: disabled, decoration. Never the only colour of
  /// text that matters.
  inkFaint,

  /// A hairline between things.
  rule,

  /// The edge of a control: a field, a checkbox. 3:1 on every ground of its
  /// tone (4.5:1 at high contrast).
  ruleStrong,

  /// The fill of what is primary or on.
  accent,

  /// Text and icons on [accent].
  onAccent,

  /// The accent as text or an icon on the background: a link. Read as
  /// [inkMuted] is.
  accentInk,

  /// Behind what is selected.
  accentSubtle,

  /// The fill of what destroys.
  danger,

  /// Text and icons on [danger].
  onDanger,

  /// Danger as text on the background: an error.
  dangerInk,

  /// Behind a message about something gone wrong.
  dangerSubtle,

  /// The ring around what has keyboard focus.
  focus,

  /// Behind selected text.
  selection,

  /// Over the app behind a dialog.
  scrim,

  /// A surface in the opposite brightness: a tooltip.
  inverse,

  /// Text on [inverse].
  onInverse,
}

/// How strongly a hue is coloured for each job, (light, dark): a ramp's
/// recipe. Lightness is not here: grounds take it from the tone, and
/// everything drawn on them from the contrast it must reach.
class KHue {
  const KHue({
    required this.hue,
    required this.ground,
    required this.ink,
    required this.solid,
    required this.tint,
    required this.mark,
    this.markHue,
    this.markLightness = (0.64, 0.71),
    this.paperLift = 0,
  });

  /// A hue made from one colour, as a person's accent is: its hue, its
  /// chroma for solids, text and marks, and the rest in proportion to
  /// Klaku's blue.
  factory KHue.fromSeed(Rgb seed) {
    final o = seed.oklch;
    final k = (o.c / KHues.accent.solid.$1).clamp(0.0, 1.5);
    (double, double) scale((double, double) v) => (v.$1 * k, v.$2 * k);
    return KHue(
      hue: o.h,
      ground: scale(KHues.accent.ground),
      ink: scale(KHues.accent.ink),
      solid: (o.c, o.c),
      tint: scale(KHues.accent.tint),
      mark: (o.c, o.c),
    );
  }

  /// Degrees, in OKLCH.
  final double hue;

  /// A ground coloured by this hue: the page, a swatch's paper.
  final (double, double) ground;

  /// Text and lines on its ground.
  final (double, double) ink;

  /// A fill written on: a primary button.
  final (double, double) solid;

  /// A fill near its ground: behind what is selected.
  final (double, double) tint;

  /// The hue at its strongest where it is small: a strip, a dot.
  final (double, double) mark;

  /// The mark's own hue, where the colour reads truer shifted: butter's
  /// mark is a deeper gold.
  final double? markHue;

  /// How light its mark is, (light, dark), unless that would not show.
  final (double, double) markLightness;

  /// How much lighter its paper is than another swatch's: yellow reads as
  /// yellow only near the top, and turns olive below.
  final double paperLift;

  static double pick((double, double) v, KBrightness b) => b == KBrightness.light ? v.$1 : v.$2;
}

/// The hues Klaku draws with.
abstract final class KHues {
  /// Warm, barely coloured: off-white and near-black, never white on black.
  static const neutral = KHue(
    hue: 100,
    ground: (0.004, 0.004),
    ink: (0.008, 0.008),
    solid: (0.009, 0.009),
    tint: (0.008, 0.008),
    mark: (0.016, 0.014),
  );

  /// Klaku blue, #2F5FB3: the accent unless the person has chosen another.
  static const accent = KHue(
    hue: 261,
    ground: (0.004, 0.006),
    ink: (0.143, 0.11),
    solid: (0.143, 0.143),
    tint: (0.018, 0.045),
    mark: (0.143, 0.12),
  );

  static const danger = KHue(
    hue: 31.5,
    ground: (0.004, 0.006),
    ink: (0.15, 0.12),
    solid: (0.153, 0.156),
    tint: (0.03, 0.05),
    mark: (0.15, 0.12),
  );

  /// Each swatch: muted, so a page of them is calm, and in the dark deep and
  /// tinted rather than bright.
  static const swatches = {
    KSwatchName.butter: KHue(
      hue: 97,
      ground: (0.087, 0.034),
      ink: (0.031, 0.05),
      solid: (0.141, 0.129),
      tint: (0.06, 0.04),
      mark: (0.141, 0.129),
      markHue: 86,
      markLightness: (0.75, 0.78),
      paperLift: 0.016,
    ),
    KSwatchName.sage: KHue(
      hue: 135,
      ground: (0.042, 0.022),
      ink: (0.037, 0.038),
      solid: (0.102, 0.094),
      tint: (0.04, 0.03),
      mark: (0.102, 0.094),
    ),
    KSwatchName.rose: KHue(
      hue: 5,
      ground: (0.037, 0.028),
      ink: (0.042, 0.028),
      solid: (0.122, 0.105),
      tint: (0.04, 0.03),
      mark: (0.122, 0.105),
      markHue: 8,
    ),
    KSwatchName.lilac: KHue(
      hue: 297,
      ground: (0.036, 0.029),
      ink: (0.044, 0.032),
      solid: (0.105, 0.095),
      tint: (0.04, 0.03),
      mark: (0.105, 0.095),
    ),
    KSwatchName.sky: KHue(
      hue: 246,
      ground: (0.028, 0.029),
      ink: (0.035, 0.027),
      solid: (0.094, 0.084),
      tint: (0.03, 0.03),
      mark: (0.094, 0.084),
      markHue: 250,
    ),
    KSwatchName.stone: KHue(
      hue: 94,
      ground: (0.0097, 0.0036),
      ink: (0.004, 0.0097),
      solid: (0.0165, 0.0136),
      tint: (0.01, 0.01),
      mark: (0.0165, 0.0136),
    ),
    KSwatchName.graphite: KHue(
      hue: 100,
      ground: (0.0036, 0.0081),
      ink: (0.008, 0.004),
      solid: (0.009, 0.009),
      tint: (0.008, 0.008),
      mark: (0.006, 0.008),
      markLightness: (0.288, 0.927),
    ),
  };
}

/// What everything drawn on a ground must reach against it, by WCAG 2's
/// ratio: the ladder a scheme is built on. A colour is worked out from its
/// ratio, not written down, so it holds on any ground, in any hue.
class KContrastTargets {
  const KContrastTargets({
    required this.rule,
    required this.faint,
    required this.edge,
    required this.muted,
    required this.ink,
    required this.mark,
    required this.onSolid,
    required this.solid,
  });

  static const normal = KContrastTargets(
    rule: 1.22,
    faint: 2.0,
    edge: 3.0,
    muted: 4.5,
    ink: 7,
    mark: 2.0,
    onSolid: 4.5,
    solid: 3.0,
  );
  static const high = KContrastTargets(
    rule: 1.6,
    faint: 3.0,
    edge: 4.5,
    muted: 7.0,
    ink: 12,
    mark: 3.0,
    onSolid: 7.0,
    solid: 3.0,
  );

  static KContrastTargets of(KContrast contrast) => contrast == KContrast.high ? high : normal;

  /// A hairline, on the tone's ground.
  final double rule;

  /// Decoration and disabled ink, on every ground of the tone.
  final double faint;

  /// A control's edge, on every ground of the tone.
  final double edge;

  /// Secondary text, the accent's and danger's text and the focus ring, on
  /// every ground of the tone and on its tints.
  final double muted;

  /// Text, on every ground of the tone: a floor. Its colour is set by
  /// lightness ([KGrounds.ink]), the same on every tone.
  final double ink;

  /// A swatch's mark, on the ground it marks.
  final double mark;

  /// Text on a solid fill.
  final double onSolid;

  /// A solid fill, against the ground it sits on.
  final double solid;
}

/// The lightness of grounds, and how a tone's other grounds sit around its
/// own: raised above, sunken and the canvas below, the same steps on every
/// tone.
abstract final class KGrounds {
  /// The page, by brightness.
  static double page(KBrightness b) => b == KBrightness.light ? 0.987 : 0.225;

  /// A swatch's paper, by brightness; graphite's runs the other way.
  static double paper(KSwatchName name, KBrightness b) => switch ((name, b)) {
    (KSwatchName.graphite, KBrightness.light) => 0.288,
    (KSwatchName.graphite, KBrightness.dark) => 0.927,
    (_, KBrightness.light) => 0.905 + KHues.swatches[name]!.paperLift,
    (_, KBrightness.dark) => 0.31,
  };

  /// From a ground to the others: (raised, sunken, canvas), on a light ground
  /// or a dark one. On a dark one the sunken and the canvas stand apart
  /// enough for a keypad's two kinds of key.
  static (double, double, double) offsets({required bool dark}) =>
      dark ? (0.045, -0.027, -0.06) : (0.013, -0.032, -0.066);

  /// Text's lightness, on a light ground or a dark one: near-black and
  /// off-white, a little further at high contrast. Less than white on a dark
  /// ground, where light text on near-black glares.
  static double ink({required bool dark, required KContrast contrast}) => switch ((dark, contrast)) {
    (false, KContrast.normal) => 0.23,
    (false, KContrast.high) => 0.17,
    (true, KContrast.normal) => 0.925,
    (true, KContrast.high) => 0.97,
  };

  /// How far a tint sits from its ground, toward the ink: a selected row's
  /// fill.
  static double tint({required bool dark}) => dark ? 0.088 : -0.055;
}

/// A ground and the hue it is coloured by: what a subtree is set on. The
/// page, a sunken well, a raised menu, a swatch's paper.
class KToneSpec {
  const KToneSpec({required this.hue, required this.ground});

  /// The page of a scheme.
  factory KToneSpec.page(KBrightness b) => KToneSpec(hue: KHues.neutral, ground: KGrounds.page(b));

  /// A swatch's paper.
  factory KToneSpec.swatch(KSwatchName name, KBrightness b) =>
      KToneSpec(hue: KHues.swatches[name]!, ground: KGrounds.paper(name, b));

  final KHue hue;

  /// The ground's lightness, OKLCH.
  final double ground;

  /// Whether what is drawn on it is lighter than it.
  bool get isDark => ground < 0.6;

  @override
  bool operator ==(Object other) => other is KToneSpec && other.hue == hue && other.ground == ground;

  @override
  int get hashCode => Object.hash(hue, ground);
}

/// Works out every [KRole] for [tone] in a scheme of [brightness] and
/// [contrast], with [accent] as its accent.
///
/// [brightness] sets how strongly each job is coloured; the tone sets which
/// way text runs and what it must read on.
Map<KRole, Rgb> resolveRoles({
  required KBrightness brightness,
  required KContrast contrast,
  required KToneSpec tone,
  KHue accent = KHues.accent,
  KHue danger = KHues.danger,
}) {
  final t = KContrastTargets.of(contrast);
  final b = brightness;
  final hue = tone.hue;
  final dark = tone.isDark;
  final (up, down, deep) = KGrounds.offsets(dark: dark);
  final groundC = KHue.pick(hue.ground, b);
  Rgb at(double l, double c, double h) => Oklch(l.clamp(0, 1), c, h).rgb;

  final background = at(tone.ground, groundC, hue.hue);
  // Raised is lighter and sunken darker on either ground; at the top,
  // raised is white.
  final raised = at(tone.ground + up, tone.ground + up >= 1 ? 0 : groundC, hue.hue);
  final sunken = at(tone.ground + down, groundC, hue.hue);
  final canvas = at(tone.ground + deep, groundC, hue.hue);
  final grounds = [background, raised, sunken, canvas];

  Rgb solve(double target, List<Rgb> on, (double, double) c, double h) =>
      _solve(target: target, on: on, chroma: KHue.pick(c, b), hue: h, from: tone.ground, lighter: dark);

  final accentSubtle = at(tone.ground + KGrounds.tint(dark: dark), KHue.pick(accent.tint, b), accent.hue);
  final dangerSubtle = at(tone.ground + KGrounds.tint(dark: dark), KHue.pick(danger.tint, b), danger.hue);
  final ink = at(KGrounds.ink(dark: dark, contrast: contrast), KHue.pick(hue.ink, b), hue.hue);
  final accentInk = solve(t.muted, [...grounds, accentSubtle], accent.ink, accent.hue);
  final (accentFill, onAccent) = _solid(accent, b, t, background);
  final (dangerFill, onDanger) = _solid(danger, b, t, background);

  return {
    KRole.background: background,
    KRole.surfaceRaised: raised,
    KRole.surfaceSunken: sunken,
    KRole.canvas: canvas,
    KRole.ink: ink,
    KRole.inkMuted: solve(t.muted, [...grounds, accentSubtle], hue.ink, hue.hue),
    KRole.inkFaint: solve(t.faint, grounds, hue.ink, hue.hue),
    KRole.rule: solve(t.rule, [background], hue.ink, hue.hue),
    KRole.ruleStrong: solve(t.edge, grounds, hue.ink, hue.hue),
    KRole.accent: accentFill,
    KRole.onAccent: onAccent,
    KRole.accentInk: accentInk,
    KRole.accentSubtle: accentSubtle,
    KRole.danger: dangerFill,
    KRole.onDanger: onDanger,
    KRole.dangerInk: solve(t.muted, [...grounds, dangerSubtle], danger.ink, danger.hue),
    KRole.dangerSubtle: dangerSubtle,
    KRole.focus: accentInk,
    KRole.selection: accentInk.withAlpha(dark ? 0.4 : 0.25),
    KRole.scrim: dark ? const Rgb(0x99000000) : ink.withAlpha(0.35),
    KRole.inverse: ink,
    KRole.onInverse: background,
  };
}

/// A swatch's mark on [on]: the colour at its own lightness, or moved off
/// [on] as far as it must be to show.
Rgb resolveMark(KSwatchName name, KBrightness b, KContrast contrast, Rgb on) {
  final hue = KHues.swatches[name]!;
  final target = KContrastTargets.of(contrast).mark;
  final chroma = KHue.pick(hue.mark, b);
  final h = hue.markHue ?? hue.hue;
  final preferred = Oklch(KHue.pick(hue.markLightness, b), chroma, h).rgb;
  if (preferred.contrastOn(on) >= target) return preferred;
  final ground = on.oklch.l;
  return _solve(target: target, on: [on], chroma: chroma, hue: h, from: ground, lighter: ground < 0.6);
}

/// The lightness nearest [from] at which a colour of [chroma] and [hue]
/// reaches [target] against every colour in [on]; or the end of the range,
/// where nothing does.
Rgb _solve({
  required double target,
  required List<Rgb> on,
  required double chroma,
  required double hue,
  required double from,
  required bool lighter,
}) {
  bool reaches(double l) => on.every((g) => Oklch(l, chroma, hue).rgb.contrastOn(g) >= target);
  var near = from, far = lighter ? 1.0 : 0.0;
  if (!reaches(far)) return Oklch(far, chroma, hue).rgb;
  for (var i = 0; i < 30; i++) {
    final mid = (near + far) / 2;
    if (reaches(mid)) {
      far = mid;
    } else {
      near = mid;
    }
  }
  return Oklch(far, chroma, hue).rgb;
}

/// A solid fill of [hue] and what is written on it: white, or a near-black
/// where white will not read, whichever lets the fill sit nearest its own
/// lightness while the writing reads on it and the fill shows on [ground].
(Rgb, Rgb) _solid(KHue hue, KBrightness b, KContrastTargets t, Rgb ground) {
  final c = KHue.pick(hue.solid, b);
  final preferred = b == KBrightness.light ? 0.515 : 0.545;
  (Rgb, Rgb, double)? best;
  for (final on in [const Rgb(0xFFFFFFFF), _nearBlack]) {
    for (var i = 0; i <= 400; i++) {
      // Out from the preferred lightness, a step each way in turn.
      final l = preferred + (i.isEven ? 1 : -1) * ((i + 1) ~/ 2) * 0.0025;
      if (l <= 0 || l >= 1) continue;
      final fill = Oklch(l, c, hue.hue).rgb;
      if (on.contrastOn(fill) >= t.onSolid && fill.contrastOn(ground) >= t.solid) {
        final distance = (l - preferred).abs();
        if (best == null || distance < best.$3) best = (fill, on, distance);
        break;
      }
    }
  }
  return best == null ? (_nearBlack, ground) : (best.$1, best.$2);
}

/// Writing on a fill too light for white.
const _nearBlack = Rgb(0xFF1F1E1A);

/// The smallest WCAG 2 ratio of [rgb] against any of [grounds].
double worstContrast(Rgb rgb, Iterable<Rgb> grounds) => grounds.map(rgb.contrastOn).reduce(math.min);
