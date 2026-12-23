import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import 'theme.dart';

/// Whether surfaces may be translucent, frosting what's behind them. This is
/// the user's preference; [KApp] sets it. High contrast turns it off, so every
/// surface is solid.
///
/// {@category Theme}
class KTransparency extends InheritedWidget {
  const KTransparency({required this.enabled, required super.child, super.key});

  final bool enabled;

  /// Whether a surface here may be translucent: the nearest [KTransparency]'s
  /// value, on by default, and always off in high contrast.
  static bool of(BuildContext context) {
    if (KlakuTheme.of(context).scheme.contrast == KContrast.high) return false;
    return context.dependOnInheritedWidgetOfExactType<KTransparency>()?.enabled ?? true;
  }

  @override
  bool updateShouldNotify(KTransparency oldWidget) => enabled != oldWidget.enabled;
}
