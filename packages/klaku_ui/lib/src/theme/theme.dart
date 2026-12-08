import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/metrics.dart';
import '../foundation/swatches.dart';
import '../foundation/typography.dart';

/// Everything a component draws by: colours, swatches, type, density and
/// shadows. [KlakuThemeData.light] and [KlakuThemeData.dark] are the theme;
/// an app changes [density], not the look.
@immutable
class KlakuThemeData {
  const KlakuThemeData({
    required this.colors,
    required this.swatches,
    required this.typography,
    required this.density,
    required this.shadows,
  });

  factory KlakuThemeData.light({KDensity density = KDensity.compact}) => KlakuThemeData(
        colors: KColors.light,
        swatches: KSwatches.light,
        typography: KTypography.standard,
        density: density,
        shadows: KShadows.light,
      );

  factory KlakuThemeData.dark({KDensity density = KDensity.compact}) => KlakuThemeData(
        colors: KColors.dark,
        swatches: KSwatches.dark,
        typography: KTypography.standard,
        density: density,
        shadows: KShadows.dark,
      );

  final KColors colors;
  final KSwatches swatches;
  final KTypography typography;
  final KDensity density;
  final KShadows shadows;

  Brightness get brightness => colors.brightness;

  KlakuThemeData copyWith({KColors? colors, KSwatches? swatches, KTypography? typography, KDensity? density, KShadows? shadows}) =>
      KlakuThemeData(
        colors: colors ?? this.colors,
        swatches: swatches ?? this.swatches,
        typography: typography ?? this.typography,
        density: density ?? this.density,
        shadows: shadows ?? this.shadows,
      );

  /// Between two themes, as a change of brightness animates. Density does
  /// not animate: it changes layout.
  static KlakuThemeData lerp(KlakuThemeData a, KlakuThemeData b, double t) => KlakuThemeData(
        colors: KColors.lerp(a.colors, b.colors, t),
        swatches: KSwatches.lerp(a.swatches, b.swatches, t),
        typography: KTypography.lerp(a.typography, b.typography, t),
        density: t < 0.5 ? a.density : b.density,
        shadows: KShadows.lerp(a.shadows, b.shadows, t),
      );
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
    _data = visitor(_data, widget.data, (value) => _KlakuThemeDataTween(begin: value as KlakuThemeData)) as _KlakuThemeDataTween?;
  }

  @override
  Widget build(BuildContext context) => KlakuTheme(data: _data!.evaluate(animation), child: widget.child);
}
