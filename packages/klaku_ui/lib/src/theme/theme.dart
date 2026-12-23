import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/metrics.dart';
import '../foundation/typography.dart';

/// Everything components draw with: the [scheme], the colors and swatches
/// computed from it, typography, density and shadows. An app chooses the scheme
/// (or lets the system choose) and the density, not the look.
///
/// Themes with equal values compare equal, so rebuilding an unchanged theme
/// rebuilds nothing below it.
///
/// {@category Theme}
@immutable
class KlakuThemeData {
  const KlakuThemeData({
    required this.scheme,
    required this.colors,
    required this.swatches,
    required this.typography,
    required this.density,
    required this.shadows,
  });

  /// The theme for [scheme] at [density].
  factory KlakuThemeData.from(KScheme scheme, {KDensity density = KDensity.compact}) => KlakuThemeData(
    scheme: scheme,
    colors: scheme.colors,
    swatches: scheme.swatches,
    typography: KTypography.standard,
    density: density,
    shadows: scheme.brightness == Brightness.light ? KShadows.light : KShadows.dark,
  );

  factory KlakuThemeData.light({KDensity density = KDensity.compact}) =>
      KlakuThemeData.from(KScheme.light, density: density);

  factory KlakuThemeData.dark({KDensity density = KDensity.compact}) =>
      KlakuThemeData.from(KScheme.dark, density: density);

  /// The scheme that [colors] and [swatches] were computed from, and that any
  /// tone set on part of the page is computed from.
  final KScheme scheme;

  /// The colors for this theme's background: the page, or a tone.
  final KColors colors;
  final KSwatches swatches;
  final KTypography typography;
  final KDensity density;
  final KShadows shadows;

  /// Whether the background is light or dark.
  Brightness get brightness => colors.brightness;

  KlakuThemeData copyWith({
    KScheme? scheme,
    KColors? colors,
    KSwatches? swatches,
    KTypography? typography,
    KDensity? density,
    KShadows? shadows,
  }) => KlakuThemeData(
    scheme: scheme ?? this.scheme,
    colors: colors ?? this.colors,
    swatches: swatches ?? this.swatches,
    typography: typography ?? this.typography,
    density: density ?? this.density,
    shadows: shadows ?? this.shadows,
  );

  /// Interpolates between two themes, as when brightness changes. The scheme is
  /// the target's from the first frame, so a tone on part of the page animates
  /// with the page. Density doesn't animate; the nearer theme's is used.
  static KlakuThemeData lerp(KlakuThemeData a, KlakuThemeData b, double t) {
    if (a == b) return a;
    return KlakuThemeData(
      scheme: t == 0 ? a.scheme : b.scheme,
      colors: KColors.lerp(a.colors, b.colors, t),
      swatches: KSwatches.lerp(a.swatches, b.swatches, t),
      typography: KTypography.lerp(a.typography, b.typography, t),
      density: t < 0.5 ? a.density : b.density,
      shadows: KShadows.lerp(a.shadows, b.shadows, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KlakuThemeData &&
      other.scheme == scheme &&
      other.colors == colors &&
      other.swatches == swatches &&
      other.typography == typography &&
      other.density == density &&
      other.shadows == shadows;

  @override
  int get hashCode => Object.hash(scheme, colors, swatches, typography, density, shadows);
}

/// Provides [data] to everything below it. As an [InheritedTheme], it lets a
/// menu or dialog in the overlay use the theme of whatever opened it.
///
/// {@category Theme}
class KlakuTheme extends InheritedTheme {
  const KlakuTheme({required this.data, required super.child, super.key});

  final KlakuThemeData data;

  /// The nearest theme, or light and compact if there is none, so widgets draw
  /// in tests without one.
  static KlakuThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KlakuTheme>()?.data ?? _fallback;

  static final _fallback = KlakuThemeData.light();

  @override
  bool updateShouldNotify(KlakuTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) => KlakuTheme(data: data, child: child);
}

/// A [KlakuTheme] that animates between themes, as when the system switches to
/// dark mode.
///
/// {@category Theme}
class AnimatedKlakuTheme extends ImplicitlyAnimatedWidget {
  const AnimatedKlakuTheme({
    required this.data,
    required this.child,
    super.duration = const Duration(milliseconds: 250),
    super.curve = Curves.easeInOut,
    super.key,
  });

  final KlakuThemeData data;
  final Widget child;

  @override
  AnimatedWidgetBaseState<AnimatedKlakuTheme> createState() => _AnimatedKlakuThemeState();
}

class _KlakuThemeDataTween extends Tween<KlakuThemeData> {
  _KlakuThemeDataTween({super.begin});

  @override
  KlakuThemeData lerp(double t) => KlakuThemeData.lerp(begin!, end!, t);
}

class _AnimatedKlakuThemeState extends AnimatedWidgetBaseState<AnimatedKlakuTheme> {
  _KlakuThemeDataTween? _data;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _data = visitor(
      _data,
      widget.data,
      (value) => _KlakuThemeDataTween(begin: value as KlakuThemeData),
    ) as _KlakuThemeDataTween?;
  }

  @override
  Widget build(BuildContext context) => KlakuTheme(data: _data!.evaluate(animation), child: widget.child);
}

/// Lays out [child] at another [density]: a compact toolbar on a phone page, or
/// a comfortable keypad on the desktop.
///
/// {@category Theme}
class KDensityScope extends StatelessWidget {
  const KDensityScope({required this.density, required this.child, super.key});

  final KDensity density;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return KlakuTheme(
      data: theme.copyWith(density: density),
      child: child,
    );
  }
}
