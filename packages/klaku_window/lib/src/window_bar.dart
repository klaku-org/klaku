import 'dart:math';

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// The bar across the top of a window that shows one piece of work, such as a
/// note: its commands, and the handle used to move the window, in the work's
/// colour.
///
/// It has the same measurements as a list header, so every window's top looks
/// the same: a band with 8px of padding around the buttons, the first and last
/// icons aligned with the content's margin, and no divider below. The bar and
/// the content below it are one surface, separated by space only.
///
/// Above a page next to a sidebar (`KSidebarPage`), it is the window's only
/// line of chrome, with its outer icons [iconInset] from the window edges, on
/// the page's background. It holds back and forward, then the trail ending in
/// the current place (`KTrail(here:)`) filling the remaining room, then search,
/// the page's commands, and close last. Above the sidebar there's a separate
/// bar serving as the sidebar's header, holding its `KSidebarToggle`. The
/// page's large title sits below the bar and scrolls.
///
/// {@category Window}
class WindowBar extends StatelessWidget {
  const WindowBar({required this.children, this.visible = true, this.onDragStart, this.iconInset, super.key});

  /// The bar's height at the density of [context].
  static double heightOf(BuildContext context) => KIconButton.heightOf(context) + 2 * _band(context);

  static double _band(BuildContext context) =>
      KlakuTheme.of(context).density == KDensity.compact ? KSpace.s8 : KSpace.s4;

  /// Room for three buttons.
  static const _minWidth = 3 * 40.0;

  final List<Widget> children;

  /// When false the bar fades out but keeps its space, so the content below
  /// never moves.
  final bool visible;
  final VoidCallback? onDragStart;

  /// How far from the bar's ends the first and last icons sit. Defaults to the
  /// content margin. Next to a sidebar, use `KSidebar.iconInset` to match the
  /// sidebar's icons: the bar then aligns with the window edges, while the page
  /// below aligns with its own margins.
  final double? iconInset;

  @override
  Widget build(BuildContext context) {
    final gutter = KLayoutGrid.of(context).margin;
    // The buttons hang out past the gutter by their icons' inset, so the
    // icons are what line up with the words.
    // No nearer the edge than the button itself: under a finger its icon
    // sits farther in than [iconInset].
    final side = max(0.0, (iconInset ?? gutter) - KIconButton.opticalInset(context));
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

/// The top of a window headed by its title, like the list and settings windows:
/// a [KPageTitle] with the window's [actions] and finally its close button on
/// the title's row, like a dialog header. The whole band can be dragged to move
/// the window.
///
/// [onDragStart] and [onClose] are for frameless windows. Without either, this
/// is just the header, for a framed window or a page on a phone.
///
/// {@category Window}
class WindowTitle extends StatelessWidget {
  const WindowTitle({required this.title, this.actions = const [], this.onDragStart, this.onClose, super.key});

  final String title;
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
          actions: [
            ...actions,
            if (onClose case final close?) KIconButton(icon: KIcons.x, tooltip: 'Close', onPressed: close),
          ],
        ),
      ],
    );
  }
}
