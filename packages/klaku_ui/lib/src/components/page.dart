import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../theme/theme.dart';

/// A whole screen, in place of `Scaffold`: filled with [background], kept
/// clear of the system's bars and notches, and shrunk above the on-screen
/// keyboard so what is being typed stays in view.
class KPage extends StatelessWidget {
  const KPage({required this.child, this.background, this.avoidKeyboard = true, super.key});

  final Widget child;

  /// The theme's background, by default.
  final Color? background;

  final bool avoidKeyboard;

  @override
  Widget build(BuildContext context) {
    final keyboard = avoidKeyboard ? MediaQuery.viewInsetsOf(context).bottom : 0.0;
    return ColoredBox(
      color: background ?? KlakuTheme.of(context).colors.background,
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: avoidKeyboard,
          child: SafeArea(child: child),
        ),
      ),
    );
  }
}

/// Lays [child] out at least [KLayoutGrid.narrowest] wide, cut off where
/// the room is less, rather than squeezed until its words overflow.
///
/// A window manager maps a window at a sliver before giving it its size;
/// until then the window is cut off, not squeezed.
class KNarrowest extends StatelessWidget {
  const KNarrowest({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= KLayoutGrid.narrowest) return child;
          return ClipRect(
            child: OverflowBox(
              alignment: AlignmentDirectional.topStart,
              minWidth: KLayoutGrid.narrowest,
              maxWidth: KLayoutGrid.narrowest,
              child: child,
            ),
          );
        },
      );
}

/// A scroll view whose [children] sit at its foot, within a thumb's reach,
/// until there are enough of them to fill it; then it scrolls as any list
/// does. For a phone's start screen, where what is pressed most is set low
/// and what is read sits above it: Metro's start began at the top, out of
/// reach.
class KReachScroll extends StatelessWidget {
  const KReachScroll({required this.children, this.padding = EdgeInsets.zero, super.key});

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        // At least as tall as the room, and the children at its foot; taller,
        // it scrolls. No intrinsic sizes asked of them, which a grid laid
        // out by its width cannot give.
        builder: (context, room) => SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: room.maxHeight - padding.vertical),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
        ),
      );
}
