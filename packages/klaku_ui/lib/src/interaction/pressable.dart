import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Builds a control from its current states.
///
/// {@category Interaction}
typedef KStatesBuilder = Widget Function(BuildContext context, Set<WidgetState> states);

/// A pressable control drawn by [builder]: the behavior every Klaku control
/// shares, with no look of its own.
///
/// It responds to tap, click, Enter and Space; is focusable with Tab; and tells
/// [builder] which of [WidgetState.hovered], [WidgetState.pressed],
/// [WidgetState.focused], [WidgetState.selected] and [WidgetState.disabled]
/// apply. Focused means focus that should be visible: from the keyboard, not
/// focus left on a control by a click. It's disabled when [onPressed] is null.
///
/// With touch, its hit area is at least the density's [KDensity.minHitSize],
/// whatever it draws.
///
/// {@category Interaction}
class KPressable extends StatefulWidget {
  const KPressable({
    required this.builder,
    required this.onPressed,
    this.onLongPress,
    this.onContextMenu,
    this.selected = false,
    this.focusNode,
    this.autofocus = false,
    this.takesFocus = true,
    this.semanticLabel,
    this.semanticIdentifier,
    this.semanticsButton = true,
    this.semanticsChecked,
    this.semanticsToggled,
    this.semanticsInGroup = false,
    this.semanticsLink = false,
    this.semanticsRole,
    this.semanticsValue,
    this.focusableWhenDisabled = false,
    this.semanticsHint,
    this.mouseCursor,
    this.enlargeHitArea = true,
    super.key,
  });

  final KStatesBuilder builder;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;

  /// Called on right-click, long-press with touch, or the menu key, with the
  /// position to open a menu at, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Whether pressing it, or tabbing to it, takes focus. False for controls
  /// that must leave focus where it is, such as a key or a suggestion pressed
  /// while typing in a field. Screen readers can still press it.
  final bool takesFocus;

  /// The screen reader label, when what's drawn doesn't convey it (e.g. an
  /// icon).
  final String? semanticLabel;

  /// A stable identifier, constant across frames, for tests and agents to find
  /// it by, e.g. `key.7`. Not announced by screen readers.
  final String? semanticIdentifier;

  /// Whether screen readers announce it as a button. False for controls that
  /// announce their own role, such as checkboxes.
  final bool semanticsButton;
  final bool? semanticsChecked;
  final bool? semanticsToggled;

  /// Whether screen readers announce it as part of a single-choice group, like
  /// a radio button.
  final bool semanticsInGroup;

  /// Whether screen readers announce it as a link, for controls that navigate.
  final bool semanticsLink;

  /// The semantic role, when it isn't a button, e.g. a tab. A tab announces
  /// whether it's [selected] either way.
  final SemanticsRole? semanticsRole;

  /// The value screen readers announce, e.g. `Working` while a press is
  /// running.
  final String? semanticsValue;

  /// Whether it stays focusable with Tab while disabled (pressing it does
  /// nothing). For controls that explain why they're disabled, which keyboard
  /// users must be able to reach, like WAI-ARIA's aria-disabled.
  final bool focusableWhenDisabled;

  /// Extra information screen readers read after the label, such as why it's
  /// disabled.
  final String? semanticsHint;

  /// The mouse cursor over it. Defaults to a click cursor when enabled.
  final MouseCursor? mouseCursor;

  /// Whether to expand to the density's minimum hit size. False for controls
  /// already sized for touch, such as list rows.
  final bool enlargeHitArea;

  @override
  State<KPressable> createState() => _KPressableState();
}

class _KPressableState extends State<KPressable> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _activate()),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => _activate()),
  };

  void _activate() {
    widget.onPressed?.call();
  }

  // Never focused, for a pressable that must not take the focus.
  FocusNode? _untouchable;

  FocusNode? get _focusNode {
    if (widget.takesFocus) return widget.focusNode;
    return _untouchable ??= FocusNode(
      debugLabel: 'KPressable, takes no focus',
      canRequestFocus: false,
      skipTraversal: true,
    );
  }

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_highlightModeChanged);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlightModeChanged);
    _untouchable?.dispose();
    super.dispose();
  }

  // Kept here rather than taken from FocusableActionDetector's highlight
  // callbacks, which miss a change from touch to mouse and then show no
  // focus at all.
  void _highlightModeChanged(FocusHighlightMode mode) {
    if (mounted) setState(() {});
  }

  bool get _showsFocus => _focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  void _setPressed(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  Set<WidgetState> get _states => {
    if (!_enabled) WidgetState.disabled,
    if (_enabled && _hovered) WidgetState.hovered,
    if (_enabled && _pressed) WidgetState.pressed,
    if ((_enabled || widget.focusableWhenDisabled) && _showsFocus) WidgetState.focused,
    if (widget.selected) WidgetState.selected,
  };

  @override
  void didUpdateWidget(KPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final onContextMenu = widget.onContextMenu;
    Widget child = Builder(builder: (context) => widget.builder(context, _states));

    final minHit = KlakuTheme.of(context).density.minHitSize;
    if (widget.enlargeHitArea && minHit > 0) {
      child = ConstrainedBox(
        constraints: BoxConstraints(minWidth: minHit, minHeight: minHit),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      );
    }

    return Semantics(
      container: true,
      button: widget.semanticsButton,
      enabled: _enabled,
      role: widget.semanticsRole,
      selected: widget.semanticsRole == SemanticsRole.tab ? widget.selected : (widget.selected ? true : null),
      checked: widget.semanticsChecked,
      inMutuallyExclusiveGroup: widget.semanticsInGroup ? true : null,
      link: widget.semanticsLink ? true : null,
      toggled: widget.semanticsToggled,
      label: widget.semanticLabel,
      value: widget.semanticsValue,
      hint: widget.semanticsHint,
      identifier: widget.semanticIdentifier,
      onTap: widget.onPressed,
      onLongPress: widget.onLongPress,
      child: FocusableActionDetector(
        enabled: _enabled || widget.focusableWhenDisabled,
        focusNode: _focusNode,
        autofocus: widget.autofocus,
        actions: _actions,
        shortcuts: onContextMenu == null
            ? const {}
            : {
                const SingleActivator(LogicalKeyboardKey.contextMenu): VoidCallbackIntent(
                  () => _openMenuAtSelf(onContextMenu),
                ),
                const SingleActivator(LogicalKeyboardKey.f10, shift: true): VoidCallbackIntent(
                  () => _openMenuAtSelf(onContextMenu),
                ),
              },
        mouseCursor: widget.mouseCursor ?? (_enabled ? SystemMouseCursors.click : SystemMouseCursors.basic),
        onFocusChange: (value) => setState(() => _focused = value),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => _setPressed(true) : null,
            onTapUp: _enabled ? (_) => _setPressed(false) : null,
            onTapCancel: _enabled ? () => _setPressed(false) : null,
            onTap: widget.onPressed,
            onLongPress: widget.onLongPress ?? (onContextMenu == null ? null : () => _openMenuAtSelf(onContextMenu)),
            onSecondaryTapUp: onContextMenu == null ? null : (details) => onContextMenu(details.globalPosition),
            child: ExcludeSemantics(excluding: widget.semanticLabel != null, child: child),
          ),
        ),
      ),
    );
  }

  void _openMenuAtSelf(ValueChanged<Offset> open) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    open(box.localToGlobal(box.size.center(Offset.zero)));
  }
}

/// A focus ring around [child] while [visible], in the theme's focus color,
/// showing where keyboard focus is.
///
/// Drawn just outside [child]'s edge, or just inside with [inset], for children
/// that fill to an edge that would clip it, such as list rows.
///
/// {@category Interaction}
class KFocusRing extends StatelessWidget {
  const KFocusRing({
    required this.visible,
    required this.child,
    this.radius = KRadius.control,
    this.inset = false,
    super.key,
  });

  final bool visible;
  final Widget child;
  final Radius radius;
  final bool inset;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(inset ? radius : radius + const Radius.circular(KStroke.focus)),
        border: Border.all(
          color: KlakuTheme.of(context).colors.focus,
          width: KStroke.focus,
          strokeAlign: inset ? BorderSide.strokeAlignInside : BorderSide.strokeAlignOutside,
        ),
      ),
      child: child,
    );
  }
}

/// Convenience getters for a control's states.
///
/// {@category Interaction}
extension KStates on Set<WidgetState> {
  bool get isDisabled => contains(WidgetState.disabled);
  bool get isFocused => contains(WidgetState.focused);
  bool get isSelected => contains(WidgetState.selected);
}
