import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// The foot of a screen held in one hand: search, and a button or two
/// beside it, under a rule, within a thumb's reach. A phone's start and
/// each folder on it have one: [child] is the search, a [KSearchField] that
/// filters in place or a press that opens search; [actions] are icon
/// buttons, the way to all apps on a start.
///
/// A screen with commands of its own has a [KCommandBar] instead; one or
/// the other, not both.
class KFootBar extends StatelessWidget {
  const KFootBar({required this.child, this.actions = const [], super.key});

  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final margin = KLayoutGrid.of(context).margin;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin),
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.colors.rule))),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: KSpace.s8),
          child: Row(children: [
            Expanded(child: child),
            for (final action in actions) ...[const SizedBox(width: KSpace.s8), action],
          ]),
        ),
      ),
    );
  }
}
