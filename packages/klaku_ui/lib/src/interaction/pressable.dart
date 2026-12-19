import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Builds what a control draws from the states it is in.
typedef KStatesBuilder = Widget Function(BuildContext context, Set<WidgetState> states);

/// Something to press, drawn by [builder]: the behaviour every Klaku control
/// shares, with no look of its own.
///
/// It takes a tap, a click, Enter or Space; is reached by Tab; and tells
/// [builder] which of [WidgetState.hovered], [WidgetState.pressed],
/// [WidgetState.focused], [WidgetState.selected] and [WidgetState.disabled]
/// it is in. Focused means focus that should show: by the keyboard, not left
/// on a control by a click. It is disabled when [onPressed] is null.
///
/// Under a finger it answers over at least the density's
/// [KDensity.minHitSize], whatever it draws.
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

  /// A right click, a long press under a finger, or the menu key: where to
  /// open a menu, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Whether pressing it, or Tab, takes the focus. Off for what must leave
  /// the focus where it is: a key, or a suggested word, pressed while a
  /// field is typed in. A screen reader still presses it.
  final bool takesFocus;

  /// What a screen reader says, when what is drawn does not say it: an icon.
  final String? semanticLabel;

  /// A name for it that stays the same from frame to frame, for a test or
  /// an agent to find it by: `key.7`. A screen reader does not say it.
  final String? semanticIdentifier;

  /// Whether a screen reader calls it a button; false for a control that
  /// says what it is itself, such as a checkbox.
  final bool semanticsButton;
  final bool? semanticsChecked;
  final bool? semanticsToggled;

  /// Whether a screen reader hears it as one of a group, of which one is
  /// chosen: a radio button.
  final bool semanticsInGroup;

  /// Whether a screen reader hears it as a link, where it goes somewhere.
  final bool semanticsLink;

  /// What a screen reader calls it, where a button is not it: a tab. A tab
  /// says whether it is [selected] either way.
  final SemanticsRole? semanticsRole;

  /// What a screen reader hears it is at: `Working`, while a press runs.
  final String? semanticsValue;

  /// Whether it is still reached by Tab while disabled, pressing it doing
  /// nothing: for a control that says why it is disabled, which the
  /// keyboard must reach to hear, as WAI-ARIA's aria-disabled is.
  final bool focusableWhenDisabled;

  /// More about it, which a screen reader reads after its name: why it is
  /// disabled.
  final String? semanticsHint;

  /// The pointer over it; a click pointer when enabled, by default.
  final MouseCursor? mouseCursor;

  /// Whether to grow to the density's least hit size. Off for a control
  /// that sizes itself for touch already, such as a list row.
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

/// A ring around [child] while [visible], in the theme's focus colour: what
/// shows where the keyboard is.
///
/// Drawn just outside [child]'s edge, or just inside where [inset], for a
/// child that fills to an edge that would clip it, such as a list row.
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

/// A control's states, read as a builder needs them.
extension KStates on Set<WidgetState> {
  bool get isDisabled => contains(WidgetState.disabled);
  bool get isFocused => contains(WidgetState.focused);
  bool get isSelected => contains(WidgetState.selected);
}
