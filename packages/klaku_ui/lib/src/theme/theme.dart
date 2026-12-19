import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/metrics.dart';
import '../foundation/typography.dart';

/// Everything a component draws by: the [scheme] and the colours and
/// swatches worked out from it, type, density and shadows. An app chooses
/// the scheme (or lets the system choose it) and the density, not the look.
///
/// Two themes with the same values are equal, so a theme built again with
/// nothing changed rebuilds nothing under it.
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

  /// The theme of [scheme], at [density].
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

  /// What [colors] and [swatches] were worked out from, and what a tone
  /// set on part of the page is worked out from.
  final KScheme scheme;

  /// The colours of the ground this theme is for: the page, or a tone.
  final KColors colors;
  final KSwatches swatches;
  final KTypography typography;
  final KDensity density;
  final KShadows shadows;

  /// Whether the ground is light or dark.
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

  /// Between two themes, as a change of brightness animates. The scheme is
  /// the one being eased to from the first frame, so a tone set on part of
  /// the page eases with the page; density does not animate, and is the
  /// nearer theme's.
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

/// Hands [data] to everything under it. It is an [InheritedTheme], so a
/// menu or a dialog in the overlay draws by the theme of what opened it.
class KlakuTheme extends InheritedTheme {
  const KlakuTheme({required this.data, required super.child, super.key});

  final KlakuThemeData data;

  /// The nearest theme; light and compact where there is none, so a widget
  /// in a test draws without one.
  static KlakuThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KlakuTheme>()?.data ?? _fallback;

  static final _fallback = KlakuThemeData.light();

  @override
  bool updateShouldNotify(KlakuTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) => KlakuTheme(data: data, child: child);
}

/// A [KlakuTheme] that eases from one theme to the next, as when the system
/// turns dark.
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

/// Sets [child] at another [density]: a compact toolbar on a phone's page,
/// a keypad as comfortable as a finger needs on the desktop.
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
