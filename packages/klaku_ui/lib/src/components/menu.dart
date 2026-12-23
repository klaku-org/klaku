import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'disabled.dart';
import 'list_row.dart' show KSectionLabel;
import 'surface.dart';

/// A [MenuController] that can also open its menu at a pointer position, for
/// context menus.
///
/// {@category Feedback}
class KMenuController extends MenuController {
  Offset? _at;

  /// Opens the menu at [globalPosition], as a right-click does.
  void openAt(Offset globalPosition) {
    _at = globalPosition;
    super.open();
  }

  @override
  void open({Offset? position}) {
    _at = null;
    super.open(position: position);
  }
}

/// A menu of [items], anchored to what [builder] draws, which opens and closes
/// it through the controller it receives.
///
/// The menu opens below its anchor (aligned to the anchor's end when
/// [alignEnd]), or above it when there's no room below. When opened with the
/// keyboard, it focuses its first item and restores focus when it closes; arrow
/// keys move through it and Escape closes it. [KMenuController.openAt] opens it
/// at a point instead, as a context menu.
///
/// [items] are [KMenuItem]s, [KMenuDivider]s and [KMenuSection]s.
///
/// {@category Feedback}
class KMenuAnchor extends StatefulWidget {
  const KMenuAnchor({
    required this.items,
    this.builder,
    this.child,
    this.controller,
    this.alignEnd = false,
    this.onOpen,
    this.onClose,
    super.key,
  }) : assert(builder != null || child != null);

  final List<Widget> items;

  /// Builds the anchor, given the controller that opens the menu.
  final RawMenuAnchorChildBuilder? builder;

  /// The anchor, or the child passed to [builder] to build around.
  final Widget? child;

  /// Controls the menu from outside. One is created if not given.
  final MenuController? controller;

  /// Whether the menu aligns with its anchor's end instead of its start, for
  /// anchors at the end of a bar.
  final bool alignEnd;

  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  @override
  State<KMenuAnchor> createState() => _KMenuAnchorState();
}

class _KMenuAnchorState extends State<KMenuAnchor> {
  MenuController? _ownController;
  MenuController get _controller => widget.controller ?? (_ownController ??= MenuController());

  /// Has focus whenever anything inside the anchor does.
  final _anchorScope = FocusNode(debugLabel: 'KMenuAnchor', canRequestFocus: false, skipTraversal: true);

  /// Where focus was when the keyboard opened the menu, to restore on close.
  FocusNode? _returnFocus;

  /// Whether the menu is open, in which case Back closes it before leaving the
  /// page.
  bool _open = false;

  @override
  void dispose() {
    _anchorScope.dispose();
    super.dispose();
  }

  void _handleOpen() {
    setState(() => _open = true);
    final byKeyboard = _anchorScope.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    _returnFocus = byKeyboard ? FocusManager.instance.primaryFocus : null;
    widget.onOpen?.call();
  }

  void _handleClose() {
    if (mounted) setState(() => _open = false);
    final back = _returnFocus;
    _returnFocus = null;
    if (back != null && back.context != null) back.requestFocus();
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return RawMenuAnchor(
      controller: controller,
      consumeOutsideTaps: true,
      onOpen: _handleOpen,
      onClose: _handleClose,
      overlayBuilder: (context, info) => _MenuPanel(
        info: info,
        at: controller is KMenuController ? controller._at : null,
        alignEnd: widget.alignEnd,
        takeFocus: () => _returnFocus != null,
        close: controller.close,
        items: widget.items,
      ),
      // A menu is not a route, so back would leave the page under it: while
      // it is open, back closes it, as Escape does.
      builder: (context, controller, child) => PopScope(
        canPop: !_open,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _open) controller.close();
        },
        child: Focus(focusNode: _anchorScope, child: widget.builder?.call(context, controller, child) ?? child!),
      ),
      child: widget.child,
    );
  }
}

class _MenuPanel extends StatefulWidget {
  const _MenuPanel({
    required this.info,
    required this.at,
    required this.alignEnd,
    required this.takeFocus,
    required this.close,
    required this.items,
  });

  final RawMenuOverlayInfo info;
  final Offset? at;
  final bool alignEnd;

  /// Called after the menu appears, once the anchor knows how it was opened.
  final bool Function() takeFocus;

  /// Closes the menu when a press lands outside it.
  final VoidCallback close;
  final List<Widget> items;

  @override
  State<_MenuPanel> createState() => _MenuPanelState();
}

class _MenuPanelState extends State<_MenuPanel> {
  final _scope = FocusScopeNode(debugLabel: 'KMenu');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.takeFocus()) _scope.traversalDescendants.firstOrNull?.requestFocus();
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  // Raised over the page, whatever it was opened from: a menu on a yellow
  // note is the page's menu.
  @override
  Widget build(BuildContext context) => KTone.raised(fill: false, child: Builder(builder: _panel));

  Widget _panel(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final motion = KMotion.of(context);
    final info = widget.info;

    Offset? at = widget.at;
    if (at != null) {
      final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
      at = overlay?.globalToLocal(at);
    } else if (info.position case final position?) {
      at = info.anchorRect.topLeft + position;
    }

    return Positioned.fill(
      child: _OverPage(
        child: CustomSingleChildLayout(
          delegate: _MenuLayout(anchor: info.anchorRect, at: at, alignEnd: widget.alignEnd),
          child: TapRegion(
            groupId: info.tapRegionGroupId,
            onTapOutside: (_) => widget.close(),
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              child: FocusScope(
                node: _scope,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: motion.fast,
                  builder: (context, t, child) => Opacity(opacity: t, child: child),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: KMenuSizes.minWidth(theme.density),
                      maxWidth: KMenuSizes.maxWidth,
                    ),
                    child: IntrinsicWidth(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: KSpace.s4),
                        decoration: BoxDecoration(
                          color: colors.background,
                          border: Border.all(color: colors.rule),
                          borderRadius: const BorderRadius.all(KRadius.overlay),
                          boxShadow: theme.shadows.overlay,
                        ),
                        child: SingleChildScrollView(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.items),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A menu or popover over a window-sized barrier that captures the pointer
/// while it's open: a press outside only closes it, and nothing underneath is
/// pressed, hovered or scrolled, whatever its anchor wraps. (A context menu's
/// anchor is often the whole list it opens on, and presses on the anchor count
/// as the menu's own.)
class _OverPage extends StatelessWidget {
  const _OverPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned.fill(child: Listener(behavior: HitTestBehavior.opaque)),
      Positioned.fill(child: child),
    ],
  );
}

/// Positions a menu below its anchor or at a point, flipped above or to the
/// left when it would overflow, and kept off the overlay's edges.
class _MenuLayout extends SingleChildLayoutDelegate {
  _MenuLayout({required this.anchor, required this.at, required this.alignEnd});

  final Rect anchor;
  final Offset? at;
  final bool alignEnd;

  static const _margin = 8.0;
  static const _gap = 4.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest).deflate(const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size child) {
    double x, y;
    if (at case final at?) {
      x = at.dx + child.width > size.width - _margin ? at.dx - child.width : at.dx;
      y = at.dy + child.height > size.height - _margin ? at.dy - child.height : at.dy;
    } else {
      x = alignEnd ? anchor.right - child.width : anchor.left;
      y = anchor.bottom + _gap;
      if (y + child.height > size.height - _margin && anchor.top - _gap - child.height >= _margin) {
        y = anchor.top - _gap - child.height;
      }
    }
    return Offset(
      x.clamp(_margin, max(_margin, size.width - _margin - child.width)),
      y.clamp(_margin, max(_margin, size.height - _margin - child.height)),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout old) => anchor != old.anchor || at != old.at || alignEnd != old.alignEnd;
}

/// A menu command. Closes the menu, then calls [onPressed].
///
/// [icon] goes before the label and [shortcut] after it; [danger] colors it for
/// destructive commands. With keyboard focus it's highlighted like hover rather
/// than given a focus ring.
///
/// {@category Feedback}
class KMenuItem extends StatelessWidget {
  const KMenuItem({
    required this.label,
    required this.onPressed,
    this.icon,
    this.checked,
    this.shortcut,
    this.danger = false,
    this.disabledReason,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final String label;

  /// Called on press; null disables the item.
  final VoidCallback? onPressed;

  /// Why the item is disabled, while [onPressed] is null: shown as its tooltip,
  /// and the item is still reachable with the arrow keys. See
  /// [KButton.disabledReason].
  final String? disabledReason;

  final IconData? icon;

  /// Whether this item is the selected one, for items forming a single choice
  /// (e.g. sort order). When true a checkmark shows where the icon goes; when
  /// false that space is kept so the choices' labels line up, and screen
  /// readers announce which is checked. Null for plain commands.
  final bool? checked;

  /// A keyboard shortcut shown next to the label, localized, e.g. `Ctrl+,`.
  /// Display only: the app binds the shortcut itself, as it does every
  /// shortcut.
  final SingleActivator? shortcut;

  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final ink = danger ? colors.dangerInk : colors.ink;
    final onPressed = this.onPressed;
    return whyDisabled(
      onPressed == null ? disabledReason : null,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s4),
        child: KSurface(
          focusableWhenDisabled: disabledReason != null,
          semanticsHint: onPressed == null ? disabledReason : null,
          semanticIdentifier: semanticIdentifier,
          semanticsChecked: checked,
          onPressed: onPressed == null
              ? null
              : () {
                  MenuController.maybeOf(context)?.close();
                  onPressed();
                },
          enlargeHitArea: false,
          // The arrow keys move a light through the items; there is no ring.
          focusAsHighlight: true,
          // The wash is the ink's, even on a danger item.
          fillFor: (states) => colors.stateLayer(states, on: colors.ink),
          ink: ink,
          height: KMenuSizes.itemHeight(density),
          padding: const EdgeInsets.symmetric(horizontal: KSpace.s8),
          child: Row(
            children: [
              if (checked case final checked?) ...[
                SizedBox.square(
                  dimension: density.iconSize,
                  child: checked ? Icon(KIcons.check, size: density.iconSize, color: ink) : null,
                ),
                const SizedBox(width: KSpace.s12),
              ] else if (icon case final icon?) ...[
                Icon(icon, size: density.iconSize, color: danger ? ink : colors.inkMuted),
                const SizedBox(width: KSpace.s12),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.item.copyWith(color: ink),
                ),
              ),
              if (shortcut case final shortcut?) ...[
                const SizedBox(width: KSpace.s24),
                Text(
                  KLocalizations.of(context).shortcut(shortcut),
                  style: theme.typography.caption.copyWith(color: colors.inkMuted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A hairline divider between groups of menu items.
///
/// {@category Feedback}
class KMenuDivider extends StatelessWidget {
  const KMenuDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: KSpace.s4),
    color: KlakuTheme.of(context).colors.rule,
  );
}

/// A heading over a group of menu items forming a single choice, e.g. `Show as`
/// above tiles and list, or `Sort by` above sort options. Small, letter-spaced,
/// muted capitals, like a [KSectionLabel]. Not an item: arrow keys skip it.
///
/// {@category Feedback}
class KMenuHeading extends StatelessWidget {
  const KMenuHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      KSectionLabel(text, padding: const EdgeInsets.fromLTRB(KSpace.s12, KSpace.s8, KSpace.s12, KSpace.s4));
}

/// Arbitrary content in a menu, such as a row of colors to choose from, inset
/// from the menu's edges to align with the items' text.
///
/// {@category Feedback}
class KMenuSection extends StatelessWidget {
  const KMenuSection({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(KSpace.s12, KSpace.s8, KSpace.s12, KSpace.s8), child: child);
}

/// A panel anchored to what opens it, raised over the page, for content beyond
/// a menu's commands: a small form, a color picker. [builder] draws the anchor,
/// given the controller that opens and closes the panel; [content] is the
/// panel's content, which takes focus when it opens and restores it when it
/// closes. Escape or a press outside closes it.
///
/// Positioned like a menu: below its anchor, above it when there's no room, and
/// kept off the window edges.
///
/// {@category Feedback}
class KPopover extends StatefulWidget {
  const KPopover({
    required this.builder,
    required this.content,
    required this.label,
    this.alignEnd = false,
    this.width,
    this.semanticIdentifier,
    super.key,
  });

  final RawMenuAnchorChildBuilder builder;
  final WidgetBuilder content;

  /// The panel's screen reader label, e.g. `Colour`.
  final String label;

  final bool alignEnd;

  /// The panel's width, or its content's width when null.
  final double? width;

  /// See [KPressable.semanticIdentifier]. Applies to the panel.
  final String? semanticIdentifier;

  @override
  State<KPopover> createState() => _KPopoverState();
}

class _KPopoverState extends State<KPopover> {
  final _controller = MenuController();
  FocusNode? _returnFocus;

  @override
  Widget build(BuildContext context) => RawMenuAnchor(
    controller: _controller,
    consumeOutsideTaps: true,
    onOpen: () => _returnFocus = FocusManager.instance.primaryFocus,
    onClose: () {
      final back = _returnFocus;
      _returnFocus = null;
      if (back != null && back.context != null) back.requestFocus();
    },
    overlayBuilder: (context, info) => _PopoverPanel(info: info, popover: widget, close: _controller.close),
    builder: widget.builder,
  );
}

class _PopoverPanel extends StatefulWidget {
  const _PopoverPanel({required this.info, required this.popover, required this.close});

  final RawMenuOverlayInfo info;
  final KPopover popover;
  final VoidCallback close;

  @override
  State<_PopoverPanel> createState() => _PopoverPanelState();
}

class _PopoverPanelState extends State<_PopoverPanel> {
  final _scope = FocusScopeNode(debugLabel: 'KPopover');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scope.traversalDescendants.firstOrNull?.requestFocus();
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  // Raised over the page, whatever opened it.
  @override
  Widget build(BuildContext context) => KTone.raised(fill: false, child: Builder(builder: _panel));

  Widget _panel(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final motion = KMotion.of(context);
    final info = widget.info;
    final popover = widget.popover;
    return Positioned.fill(
      child: _OverPage(
        child: CustomSingleChildLayout(
          delegate: _MenuLayout(anchor: info.anchorRect, at: null, alignEnd: popover.alignEnd),
          child: TapRegion(
            groupId: info.tapRegionGroupId,
            onTapOutside: (_) => widget.close(),
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): widget.close},
              child: Semantics(
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: popover.label,
                identifier: popover.semanticIdentifier,
                child: FocusScope(
                  node: _scope,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: motion.fast,
                    builder: (context, t, child) => Opacity(opacity: t, child: child),
                    child: IntrinsicWidth(
                      child: Container(
                        width: popover.width,
                        padding: const EdgeInsets.all(KSpace.s16),
                        decoration: BoxDecoration(
                          color: colors.background,
                          border: Border.all(color: colors.rule),
                          borderRadius: const BorderRadius.all(KRadius.overlay),
                          boxShadow: theme.shadows.overlay,
                        ),
                        child: DefaultTextStyle(
                          style: theme.typography.body.copyWith(color: colors.ink),
                          // As tall as what is in it, not the room below the anchor.
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [Builder(builder: popover.content)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu sizes at a density: the item height, and the minimum and maximum width,
/// so short items still form a column to scan and long ones wrap at a readable
/// width.
///
/// {@category Feedback}
abstract final class KMenuSizes {
  static double itemHeight(KDensity density) => density == KDensity.compact ? 32 : 44;
  static double minWidth(KDensity density) => density == KDensity.compact ? 200 : 240;
  static const maxWidth = 320.0;
}
