import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'window_edge.dart';

/// Thin margins along every edge and corner that start a resize, standing in
/// for the frame the window does not have, and a hairline around it, so that
/// windows stacked over one another do not run together.
class ResizeFrame extends StatelessWidget {
  const ResizeFrame({required this.enabled, required this.onResize, required this.child, super.key});

  final bool enabled;
  final ValueChanged<WindowEdge> onResize;
  final Widget child;

  static const _edge = 5.0;
  static const _corner = 14.0;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    Widget grip(WindowEdge edge, MouseCursor cursor) => Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (event.buttons == kPrimaryButton) onResize(edge);
          },
          child: MouseRegion(cursor: cursor),
        );
    return Stack(
      children: [
        Positioned.fill(child: child),
        // The rule of the ground the window is on, a note's on its paper: it
        // parts two windows of one colour, dark ones too.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(decoration: BoxDecoration(border: Border.fromBorderSide(BorderSide(color: KlakuTheme.of(context).colors.rule)))),
          ),
        ),
        Positioned(left: _corner, right: _corner, top: 0, height: _edge,
            child: grip(WindowEdge.north, SystemMouseCursors.resizeUp)),
        Positioned(left: _corner, right: _corner, bottom: 0, height: _edge,
            child: grip(WindowEdge.south, SystemMouseCursors.resizeDown)),
        Positioned(top: _corner, bottom: _corner, left: 0, width: _edge,
            child: grip(WindowEdge.west, SystemMouseCursors.resizeLeft)),
        Positioned(top: _corner, bottom: _corner, right: 0, width: _edge,
            child: grip(WindowEdge.east, SystemMouseCursors.resizeRight)),
        Positioned(left: 0, top: 0, width: _corner, height: _edge,
            child: grip(WindowEdge.northWest, SystemMouseCursors.resizeUpLeft)),
        Positioned(right: 0, top: 0, width: _corner, height: _edge,
            child: grip(WindowEdge.northEast, SystemMouseCursors.resizeUpRight)),
        Positioned(left: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(WindowEdge.southWest, SystemMouseCursors.resizeDownLeft)),
        Positioned(right: 0, bottom: 0, width: _corner, height: _corner,
            child: grip(WindowEdge.southEast, SystemMouseCursors.resizeDownRight)),
      ],
    );
  }
}
