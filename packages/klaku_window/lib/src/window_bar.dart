import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// The strip across the top of a window onto one piece of work, such as a
/// note: its commands, and the handle the window moves by, in the work's
/// colour.
///
/// Measured as the list's header is, so every window has the same top: a
/// band padded 8px about its buttons, the first and last icons on the
/// gutter the words below start and end on, and a hairline across under it.
class WindowBar extends StatelessWidget {
  const WindowBar({required this.children, this.rule, this.visible = true, this.onDragStart, super.key});

  /// How tall the bar is at the density of [context].
  static double heightOf(BuildContext context) => KIconButton.heightOf(context) + 2 * _band(context);

  static double _band(BuildContext context) => KlakuTheme.of(context).density == KDensity.compact ? KSpace.s8 : KSpace.s4;

  /// Room for three buttons.
  static const _minWidth = 3 * 40.0;

  final List<Widget> children;

  /// The hairline under the bar, if any.
  final Color? rule;

  /// Faded, the bar keeps its space, so what is under it never moves.
  final bool visible;
  final VoidCallback? onDragStart;

  @override
  Widget build(BuildContext context) {
    final rule = this.rule;
    final gutter = KlakuTheme.of(context).density.gutter;
    // The buttons hang out past the gutter by their icons' inset, so the
    // icons are what line up with the words.
    final side = gutter - KIconButton.opticalInset(context);
    return SizedBox(
      height: heightOf(context),
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: KMotion.of(context).standard,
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
              ),
              // Across the window, ending the bar, as the list's header rule does.
              if (rule != null) Positioned(left: 0, right: 0, bottom: 0, height: 1, child: ColoredBox(color: rule)),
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
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: side),
                        child: Row(children: children),
                      ),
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


/// The top of a window headed by its title, as the list and the settings
/// are: a [KPageTitle] with the window's [actions] and, last, its close, on
/// the title's line, as a dialog's header has them. The band is the strip
/// the window moves by.
///
/// [onDragStart] and [onClose] are for a frameless window; with neither, it
/// is the header alone, for a window that has a frame or a page on a phone.
class WindowTitle extends StatelessWidget {
  const WindowTitle({required this.title, this.meta, this.actions = const [], this.onDragStart, this.onClose, super.key});

  final String title;
  final String? meta;
  final List<Widget> actions;
  final VoidCallback? onDragStart;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Behind the header, whose words let presses through: the whole band
        // moves the window. A raw Listener, as the note's bar has, for the
        // same reason.
        if (onDragStart case final drag?)
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (event.buttons == kPrimaryButton) drag();
              },
            ),
          ),
        KPageTitle(
          title: title,
          meta: meta,
          actions: [
            ...actions,
            if (onClose case final close?) KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: close),
          ],
        ),
      ],
    );
  }
}
