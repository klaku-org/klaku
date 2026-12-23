import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Scrolling with a thin, square scrollbar that shows while scrolling, and no
/// glow or stretch at the ends.
///
/// {@category App}
class KScrollBehavior extends ScrollBehavior {
  const KScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return child;
    final colors = KlakuTheme.of(context).colors;
    return RawScrollbar(
      controller: details.controller,
      thickness: 6,
      radius: KRadius.control,
      thumbColor: colors.ink.withValues(alpha: 0.28),
      crossAxisMargin: 2,
      mainAxisMargin: 2,
      child: child,
    );
  }

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
