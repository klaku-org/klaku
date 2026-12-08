import 'package:flutter/widgets.dart';

/// The swatches: seven colours for things a person colours themselves, such
/// as a note, a tag or a calendar. Not for the interface, whose colours are
/// [KColors].
enum KSwatchName { butter, sage, rose, lilac, sky, stone, graphite }

/// A swatch as a surface: [paper] to fill with, [ink] to write on it; and
/// [mark], the colour stronger, for where it is small.
@immutable
class KSwatch {
  const KSwatch({required this.name, required this.paper, required this.ink, required this.mark});

  final KSwatchName name;
  final Color paper;
  final Color ink;

  /// The colour where it marks something rather than fills it: a strip
  /// along a row, a dot. Paper is too pale to show at that size; ink too
  /// dark to read as the colour. Decoration only: never the one thing that
  /// tells two items apart.
  final Color mark;

  /// Secondary text on [paper].
  Color get inkMuted => ink.withValues(alpha: 0.68);

  /// A hairline on [paper].
  Color get rule => ink.withValues(alpha: 0.12);

  static KSwatch lerp(KSwatch a, KSwatch b, double t) => KSwatch(
        name: t < 0.5 ? a.name : b.name,
        paper: Color.lerp(a.paper, b.paper, t)!,
        ink: Color.lerp(a.ink, b.ink, t)!,
        mark: Color.lerp(a.mark, b.mark, t)!,
      );
}

/// Every swatch, for one brightness. Muted, so a page of them is calm; in the
/// dark, deep and tinted with light ink, except [KSwatchName.graphite], the
/// one dark swatch in the light, which turns light.
@immutable
class KSwatches {
  const KSwatches(this._byName);

  final Map<KSwatchName, KSwatch> _byName;

  static const light = KSwatches({
    KSwatchName.butter: KSwatch(name: KSwatchName.butter, paper: Color(0xFFF5E6A3), ink: Color(0xFF2A2614), mark: Color(0xFFD9A62E)),
    KSwatchName.sage: KSwatch(name: KSwatchName.sage, paper: Color(0xFFD3E4C8), ink: Color(0xFF1D2A18), mark: Color(0xFF6E9A5B)),
    KSwatchName.rose: KSwatch(name: KSwatchName.rose, paper: Color(0xFFF2D2D8), ink: Color(0xFF33191F), mark: Color(0xFFC8697D)),
    KSwatchName.lilac: KSwatch(name: KSwatchName.lilac, paper: Color(0xFFDDD5EF), ink: Color(0xFF221C33), mark: Color(0xFF8C7CC2)),
    KSwatchName.sky: KSwatch(name: KSwatchName.sky, paper: Color(0xFFCFE0EF), ink: Color(0xFF152433), mark: Color(0xFF5B8EC0)),
    KSwatchName.stone: KSwatch(name: KSwatchName.stone, paper: Color(0xFFE4E2DB), ink: Color(0xFF1D1D1B), mark: Color(0xFF9B978C)),
    KSwatchName.graphite: KSwatch(name: KSwatchName.graphite, paper: Color(0xFF2B2B29), ink: Color(0xFFF1F0EA), mark: Color(0xFF2B2B29)),
  });

  static const dark = KSwatches({
    KSwatchName.butter: KSwatch(name: KSwatchName.butter, paper: Color(0xFF3A3420), ink: Color(0xFFF1E7C2), mark: Color(0xFFD9B24A)),
    KSwatchName.sage: KSwatch(name: KSwatchName.sage, paper: Color(0xFF28332A), ink: Color(0xFFD6E6CD), mark: Color(0xFF86AE73)),
    KSwatchName.rose: KSwatch(name: KSwatchName.rose, paper: Color(0xFF3A282D), ink: Color(0xFFF2D9DE), mark: Color(0xFFD4808F)),
    KSwatchName.lilac: KSwatch(name: KSwatchName.lilac, paper: Color(0xFF2F2B3B), ink: Color(0xFFE1DBF2), mark: Color(0xFFA193D4)),
    KSwatchName.sky: KSwatch(name: KSwatchName.sky, paper: Color(0xFF22303C), ink: Color(0xFFD2E2F1), mark: Color(0xFF77A3D2)),
    KSwatchName.stone: KSwatch(name: KSwatchName.stone, paper: Color(0xFF2A2A28), ink: Color(0xFFE3E1DA), mark: Color(0xFF8E8B82)),
    KSwatchName.graphite: KSwatch(name: KSwatchName.graphite, paper: Color(0xFFE8E7E1), ink: Color(0xFF1D1D1B), mark: Color(0xFFE8E7E1)),
  });

  KSwatch operator [](KSwatchName name) => _byName[name]!;

  /// In [KSwatchName] order, as a picker shows them.
  List<KSwatch> get all => [for (final name in KSwatchName.values) this[name]];

  static KSwatches lerp(KSwatches a, KSwatches b, double t) =>
      KSwatches({for (final name in KSwatchName.values) name: KSwatch.lerp(a[name], b[name], t)});
}
