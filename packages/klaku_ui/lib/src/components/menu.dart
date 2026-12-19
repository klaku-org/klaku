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

/// A [MenuController] that can also open its menu where a pointer is, for a
/// context menu.
class KMenuController extends MenuController {
  Offset? _at;

  /// Opens the menu at [globalPosition], as a right click does.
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

/// A menu of [items], anchored to what [builder] draws, which opens and
/// closes it through the controller it is given.
///
/// The menu drops below its anchor, from the anchor's end when [alignEnd],
/// and goes above where there is no room below. Opened by the keyboard, it
/// takes focus at its first item and gives it back when it closes; the
/// arrow keys move through it and Escape closes it. A [KMenuController]'s
/// [KMenuController.openAt] opens it at a point instead, as a context menu.
///
/// [items] are [KMenuItem]s, [KMenuDivider]s and [KMenuSection]s.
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

  /// Draws the anchor, given the controller to open the menu with.
  final RawMenuAnchorChildBuilder? builder;

  /// The anchor, or what [builder] is given to build it around.
  final Widget? child;

  /// To open and close the menu from outside; one is made if not given.
  final MenuController? controller;

  /// Whether the menu lines up with its anchor's end rather than its start:
  /// for an anchor at the end of a bar.
  final bool alignEnd;

  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  @override
  State<KMenuAnchor> createState() => _KMenuAnchorState();
}

class _KMenuAnchorState extends State<KMenuAnchor> {
  MenuController? _ownController;
  MenuController get _controller => widget.controller ?? (_ownController ??= MenuController());

  /// Has focus when anything in the anchor has it.
  final _anchorScope = FocusNode(debugLabel: 'KMenuAnchor', canRequestFocus: false, skipTraversal: true);

  /// Where focus was when the keyboard opened the menu, to go back to.
  FocusNode? _returnFocus;

  /// Whether the menu is open: back closes it then, before the page.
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

  /// Asked after the menu shows, once the anchor knows how it was opened.
  final bool Function() takeFocus;

  /// A press outside the menu closes it, as everywhere.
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

/// A menu or popover over a pane the size of the window, which holds the
/// pointer while it is open: a press outside only closes it, and nothing
/// under it is pressed, hovered or scrolled, whatever its anchor wraps. (A
/// context menu's anchor is often the whole list it opens on, and presses on
/// the anchor count as the menu's own.)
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

/// Below the anchor or at a point, flipped above or to the left where it
/// would run off, and kept off the overlay's edges.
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

/// A command in a menu. It closes the menu, then calls [onPressed].
///
/// [icon] goes before the label and [shortcut] after it; [danger] colours it
/// for a command that destroys. Under the keyboard, focus washes it as hover
/// does, rather than ringing it.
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

  /// Null disables it.
  final VoidCallback? onPressed;

  /// Why it is disabled, while [onPressed] is null: its tooltip, and it is
  /// still reached by the arrows. See [KButton.disabledReason].
  final String? disabledReason;

  final IconData? icon;

  /// Whether it is the one chosen, for an item that is one of a choice (what
  /// a list is sorted by): a tick where its icon goes when true, the room
  /// kept when false so the words of the choice line up, and a screen reader
  /// hears which is checked. Null for a plain command.
  final bool? checked;

  /// The keys that do it too, shown in the app's language: `Ctrl+,`. Only
  /// shown: the app binds them, as it binds every shortcut.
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

/// A hairline between groups of menu items.
class KMenuDivider extends StatelessWidget {
  const KMenuDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: KSpace.s4),
    color: KlakuTheme.of(context).colors.rule,
  );
}

/// The name over a group of menu items that choose one of a kind, as
/// `Show as` heads tiles and list, and `Sort by` what a folder is put in
/// order by: small, spaced capitals, muted, as a [KSectionLabel]. Not an
/// item: the arrows pass it by.
class KMenuHeading extends StatelessWidget {
  const KMenuHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      KSectionLabel(text, padding: const EdgeInsets.fromLTRB(KSpace.s12, KSpace.s8, KSpace.s12, KSpace.s4));
}

/// Anything else in a menu, such as a row of colours to choose from, set in
/// from the menu's edges as its items' words are.
class KMenuSection extends StatelessWidget {
  const KMenuSection({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(KSpace.s12, KSpace.s8, KSpace.s12, KSpace.s8), child: child);
}

/// A panel anchored to what opens it, raised over the page: a small form, a
/// colour to choose, more than a menu's commands. [builder] draws the
/// anchor, given the controller that opens and closes it; [content] what is
/// in the panel, which takes the focus as it opens and gives it back as it
/// closes. Escape or a press outside closes it.
///
/// Placed as a menu is: below its anchor, above where there is no room,
/// kept off the window's edges.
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

  /// What a screen reader calls the panel: `Colour`.
  final String label;

  final bool alignEnd;

  /// The panel's width; as wide as its content when null.
  final double? width;

  /// See [KPressable.semanticIdentifier]: the panel's.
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

/// A menu's sizes, at a density: its items' height, and its least and most
/// width, so short items still make a column to read down and a long one
/// wraps to a measure.
abstract final class KMenuSizes {
  static double itemHeight(KDensity density) => density == KDensity.compact ? 32 : 44;
  static double minWidth(KDensity density) => density == KDensity.compact ? 200 : 240;
  static const maxWidth = 320.0;
}
