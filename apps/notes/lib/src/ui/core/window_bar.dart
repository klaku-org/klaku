import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';

import '../../domain/note_color.dart';

/// The strip across the top of a note or the list: commands, and the handle
/// the window moves by. Every window's is the same, in its own colour.
class WindowBar extends StatelessWidget {
  const WindowBar({required this.color, required this.children, this.visible = true, this.onDragStart, super.key});

  static const height = 36.0;

  /// Room for three buttons.
  static const _minWidth = 3 * 48.0;

  final NoteColor color;
  final List<Widget> children;

  /// Faded, the bar keeps its space, so what is under it never moves.
  final bool visible;
  final VoidCallback? onDragStart;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 150),
        // Faded commands stay where a screen reader can find them; hover is
        // not something a screen reader can do.
        alwaysIncludeSemantics: true,
        child: IgnorePointer(
          ignoring: !visible,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Behind the buttons, so a press on one is the button's alone.
              // A raw Listener, not a drag gesture: the compositor takes the
              // pointer as soon as it goes down, and a recognizer waiting to
              // see whether this is a drag would miss its moment.
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (event.buttons == kPrimaryButton) onDragStart?.call();
                },
                child: ColoredBox(color: color.band),
              ),
              // A window manager maps a window at a sliver before giving it
              // its size; until then the bar is cut off, not squeezed.
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = max(constraints.maxWidth, _minWidth);
                  return ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: width,
                      maxWidth: width,
                      child: Row(children: children),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BarButton extends StatelessWidget {
  const BarButton({required this.icon, required this.tooltip, required this.ink, required this.onPressed, super.key});

  final IconData icon;
  final String tooltip;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icon, size: 18),
        color: ink,
        tooltip: tooltip,
        onPressed: onPressed,
      );
}
