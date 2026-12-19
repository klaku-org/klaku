import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// A checkbox box for an item selected for a bulk action, where the whole item
/// is the press target: a tile's corner, a row's start. Filled with the accent
/// and checked when [checked] is true, empty when false, and filled with a dash
/// when null (indeterminate), for a select-all box when some items are
/// selected.
class Tick extends StatelessWidget {
  const Tick({required this.checked, super.key});

  final bool? checked;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density.iconSize;
    final filled = checked != false;
    return AnimatedContainer(
      duration: KMotion.of(context).fast,
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: filled ? colors.accent : colors.background,
        border: filled ? null : Border.all(color: colors.ruleStrong, width: KStroke.control),
        borderRadius: const BorderRadius.all(KRadius.control),
      ),
      child: switch (checked) {
        true => Icon(KIcons.check, size: side - KSpace.s4, color: colors.onAccent),
        null => Icon(KIcons.minus, size: side - KSpace.s4, color: colors.onAccent),
        false => null,
      },
    );
  }
}
