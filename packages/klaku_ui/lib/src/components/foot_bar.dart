import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';

/// The bottom bar of a screen used one-handed, within thumb reach: [search],
/// and the screen's main create action, [primary], a filled
/// `KIconButton(primary: true)` (New, Add). Search sits at the bottom because
/// it's what a hand does most; it rises with the keyboard, and results fill the
/// screen above.
///
/// [actions] are icon buttons between the two, for screens whose bottom bar is
/// their navigation, like a phone's home screen. A screen with its own commands
/// uses a [KCommandBar] instead, never both.
///
/// Touch only: with a pointer, the window bar holds search and the primary
/// button.
///
/// {@category Layout}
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
