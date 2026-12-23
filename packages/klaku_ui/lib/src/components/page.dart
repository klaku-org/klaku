import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../theme/theme.dart';

/// A full screen, replacing Material's `Scaffold`: filled with [background],
/// kept clear of system bars and notches, and shrunk above the on-screen
/// keyboard so the text being typed stays visible.
///
/// {@category Layout}
class KPage extends StatelessWidget {
  const KPage({required this.child, this.background, this.avoidKeyboard = true, super.key});

  final Widget child;

  /// Defaults to the theme's background.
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

/// Lays out [child] at least [KLayoutGrid.narrowest] wide, clipping it when
/// there's less room instead of squeezing it until its text overflows.
///
/// A window manager maps a window at a tiny size before giving it its real
/// size; until then the content is clipped, not squeezed.
///
/// {@category Layout}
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

/// A scroll view whose [children] sit at the bottom, within thumb reach, until
/// there are enough to fill it; then it scrolls like any list. For a phone's
/// home screen, where the most-pressed items sit low and what's read sits
/// above, instead of starting at the top, out of thumb reach.
///
/// {@category Layout}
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}
