import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';

/// The foot of a screen held in one hand, within a thumb's reach: [search],
/// and the one thing the screen makes, [primary], a filled
/// `KIconButton(primary: true)` (New, Add). Search sits low because it is
/// what a hand does most; it rises with the keyboard, and what it finds
/// fills the screen above.
///
/// [actions] are icon buttons between the two, for a screen whose foot is
/// its way about, as a phone's start is. A screen with commands of its own
/// has a [KCommandBar] instead; one or the other, not both.
///
/// Under a finger only: under a pointer the window's one bar has search
/// and the button.
class KFootBar extends StatelessWidget {
  const KFootBar({required this.search, this.primary, this.actions = const [], super.key});

  final Widget search;
  final Widget? primary;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final margin = KLayoutGrid.of(context).margin;
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, KSpace.s8, margin, KSpace.s8),
      child: Row(
        children: [
          Expanded(child: search),
          for (final action in [...actions, ?primary]) ...[const SizedBox(width: KSpace.s8), action],
        ],
      ),
    );
  }
}
