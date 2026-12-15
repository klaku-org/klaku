import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// A checkbox's box, drawn for a thing chosen to act on with others, which
/// is pressed as a whole: a tile's corner, a row's start. Filled with the
/// accent and ticked when [checked]; an empty box when not.
class Tick extends StatelessWidget {
  const Tick({required this.checked, super.key});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density.iconSize;
    return AnimatedContainer(
      duration: KMotion.of(context).fast,
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: checked ? colors.accent : colors.background,
        border: checked ? null : Border.all(color: colors.ruleStrong, width: KStroke.control),
        borderRadius: const BorderRadius.all(KRadius.control),
      ),
      child: checked ? Icon(KIcons.check, size: side - KSpace.s4, color: colors.onAccent) : null,
    );
  }
}
