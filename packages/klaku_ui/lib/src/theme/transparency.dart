import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import 'theme.dart';

/// Whether surfaces may let what is behind them show through, frosted: the
/// person's choice, as Windows' "Transparency effects" and Apple's "Reduce
/// transparency" are. [KApp] sets it; high contrast turns it off, as it does
/// on Windows, so that every surface is solid.
class KTransparency extends InheritedWidget {
  const KTransparency({required this.enabled, required super.child, super.key});

  final bool enabled;

  /// Whether a surface here may be see-through: what the nearest
  /// [KTransparency] says, on by default, and off in high contrast.
  static bool of(BuildContext context) {
    if (KlakuTheme.of(context).scheme.contrast == KContrast.high) return false;
    return context.dependOnInheritedWidgetOfExactType<KTransparency>()?.enabled ?? true;
  }

  @override
  bool updateShouldNotify(KTransparency oldWidget) => enabled != oldWidget.enabled;
}
