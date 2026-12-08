import 'dart:math';

import 'package:flutter/widgets.dart';

/// Lays [child] out at least [width] wide, cut off where the room is less.
///
/// A window manager maps a window at a sliver before giving it its size;
/// until then the window is cut off, not squeezed into overflowing.
class AtLeastWide extends StatelessWidget {
  const AtLeastWide({required this.width, required this.child, super.key});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= width) return child;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: max(constraints.maxWidth, width),
              maxWidth: max(constraints.maxWidth, width),
              child: child,
            ),
          );
        },
      );
}
