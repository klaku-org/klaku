import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'window_edge.dart';

/// Thin resize grips along every edge and corner, standing in for the frame the
/// window doesn't have, plus a hairline border so that overlapping windows
/// don't blend together.
///
/// The grips sit over the window's own edges, or, with [outside], in a band of
/// that width around it. The latter is for a frame drawn around another
/// program's window, whose edges belong to that program, so a press on a grip
/// only reaches the frame.
///
/// {@category Window}
class ResizeFrame extends StatelessWidget {
  const ResizeFrame({required this.enabled, required this.onResize, required this.child, this.outside = 0, super.key});

  final bool enabled;
  final ValueChanged<WindowEdge> onResize;
  final Widget child;

  /// Width of the band around [child] that holds the grips. Zero places them
  /// over [child]'s edges. The frame is this much larger than [child] on every
  /// side.
  final double outside;

  static const _edge = 5.0;
  static const _corner = 14.0;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return outside > 0 ? Padding(padding: EdgeInsets.all(outside), child: child) : child;
    Widget grip(WindowEdge edge, MouseCursor cursor) => Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (event.buttons == kPrimaryButton) onResize(edge);
      },
      child: MouseRegion(cursor: cursor),
    );
    final edge = outside > 0 ? outside : _edge;
    final corner = outside > 0 ? outside + _corner - _edge : _corner;
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(padding: EdgeInsets.all(outside), child: child),
        ),
        // The rule of the ground the window is on, a note's on its paper: it
        // parts two windows of one colour, dark ones too.
        Positioned.fill(
          left: outside,
          top: outside,
          right: outside,
          bottom: outside,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.fromBorderSide(BorderSide(color: KlakuTheme.of(context).colors.rule)),
              ),
            ),
          ),
        ),
        Positioned(
          left: corner,
          right: corner,
          top: 0,
          height: edge,
          child: grip(WindowEdge.north, SystemMouseCursors.resizeUp),
        ),
        Positioned(
          left: corner,
          right: corner,
          bottom: 0,
          height: edge,
          child: grip(WindowEdge.south, SystemMouseCursors.resizeDown),
        ),
        Positioned(
          top: corner,
          bottom: corner,
          left: 0,
          width: edge,
          child: grip(WindowEdge.west, SystemMouseCursors.resizeLeft),
        ),
        Positioned(
          top: corner,
          bottom: corner,
          right: 0,
          width: edge,
          child: grip(WindowEdge.east, SystemMouseCursors.resizeRight),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: corner,
          height: edge,
          child: grip(WindowEdge.northWest, SystemMouseCursors.resizeUpLeft),
        ),
        Positioned(
          right: 0,
          top: 0,
          width: corner,
          height: edge,
          child: grip(WindowEdge.northEast, SystemMouseCursors.resizeUpRight),
        ),
        Positioned(
          left: 0,
          bottom: 0,
          width: corner,
          height: corner,
          child: grip(WindowEdge.southWest, SystemMouseCursors.resizeDownLeft),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          width: corner,
          height: corner,
          child: grip(WindowEdge.southEast, SystemMouseCursors.resizeDownRight),
        ),
      ],
    );
  }
}
