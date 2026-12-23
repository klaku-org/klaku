import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';

/// Builds a pressable's decoration from the [fill] its [states] resolve to, for
/// shapes a [BoxDecoration] can't draw, such as a list row's strip and divider,
/// or a swatch's selection ring. The decoration must lerp to one built from a
/// different fill.
///
/// {@category Layout}
typedef KSurfaceDecoration = Decoration Function(Color fill, Set<WidgetState> states);

/// A color resolved from a surface's states.
///
/// {@category Layout}
typedef KStateColor = Color Function(Set<WidgetState> states);

/// The visual layer for every Klaku control that's a patch of color: a button,
/// list row, tile, checkbox box or menu item is each one of these plus its own
/// content.
///
/// It's filled with [color] (or nothing) and draws content in [ink], which text
/// and icons inside inherit unless they override it. Hover and press add an
/// overlay in its ink ([KColors.stateLayer]); [selected] tints it with its ink,
/// or fills it with [selectedColor]. For anything more complex, [fillFor] and
/// [inkFor] resolve the fill and ink per state set, as for a close button that
/// turns red.
///
/// Keyboard focus draws a ring outside its edge, or inside with [focusInset],
/// or with [focusAsHighlight] highlights it like hover, as menu items are
/// highlighted when arrowing through them. When disabled it fades to 40% unless
/// [fadeWhenDisabled] is false. With [pressScale], pressing scales it down to
/// that factor.
///
/// Its behavior comes from [KPressable]: tap, click, Enter and Space, Tab
/// focus, right-click or long-press for a menu, and semantics. With [states]
/// given, it takes no input and draws for those states: for part of a larger
/// control, such as a checkbox's box, which its label also presses. With
/// [pressable] false it draws only for [selected], for a read-only row.
///
/// {@category Layout}
class KSurface extends StatelessWidget {
  const KSurface({
    required this.child,
    required this.onPressed,
    this.onLongPress,
    this.onContextMenu,
    this.color,
    this.ink,
    this.selectedColor,
    this.fillFor,
    this.inkFor,
    this.border,
    this.borderRadius = const BorderRadius.all(KRadius.control),
    this.decoration,
    this.width,
    this.height,
    this.constraints,
    this.padding,
    this.alignment,
    this.pressScale,
    this.focusInset = false,
    this.focusAsHighlight = false,
    this.fadeWhenDisabled = true,
    this.pressable = true,
    this.states,
    this.selected = false,
    this.focusNode,
    this.autofocus = false,
    this.takesFocus = true,
    this.semanticLabel,
    this.semanticIdentifier,
    this.semanticsButton = true,
    this.semanticsToggled,
    this.semanticsChecked,
    this.semanticsRole,
    this.semanticsValue,
    this.focusableWhenDisabled = false,
    this.semanticsHint,
    this.enlargeHitArea = true,
    super.key,
  });

  /// A surface that's part of a larger control: drawn for [states] provided by
  /// that control's [KPressable], taking no input of its own.
  const KSurface.part({
    required this.child,
    required Set<WidgetState> this.states,
    this.color,
    this.ink,
    this.selectedColor,
    this.fillFor,
    this.inkFor,
    this.border,
    this.borderRadius = const BorderRadius.all(KRadius.control),
    this.decoration,
    this.width,
    this.height,
    this.constraints,
    this.padding,
    this.alignment,
    this.focusInset = false,
    this.fadeWhenDisabled = true,
    super.key,
  }) : onPressed = null,
       onLongPress = null,
       onContextMenu = null,
       pressScale = null,
       focusAsHighlight = false,
       pressable = false,
       selected = false,
       focusNode = null,
       autofocus = false,
       takesFocus = true,
       semanticLabel = null,
       semanticIdentifier = null,
       semanticsButton = false,
       semanticsToggled = null,
       semanticsChecked = null,
       semanticsRole = null,
       semanticsValue = null,
       focusableWhenDisabled = false,
       semanticsHint = null,
       enlargeHitArea = false;

  final Widget child;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<Offset>? onContextMenu;

  /// The fill color, or none when null.
  final Color? color;

  /// The content color. Defaults to the theme's ink.
  final Color? ink;

  /// The fill when [selected]. Defaults to [color] tinted with [ink].
  final Color? selectedColor;

  /// Resolves the fill per state set, replacing [color], [selectedColor] and
  /// the overlay.
  final KStateColor? fillFor;

  /// Resolves the ink per state set, replacing [ink].
  final KStateColor? inkFor;

  /// A border, as on an outlined button.
  final BoxBorder? border;

  final BorderRadius borderRadius;

  /// A custom decoration, replacing the fill, [border] and [borderRadius].
  final KSurfaceDecoration? decoration;

  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry? alignment;

  /// The scale to shrink to when pressed, as tiles do (e.g. 0.97). No scaling
  /// when null.
  final double? pressScale;

  /// Whether the focus ring is drawn inside the edge, for surfaces that fill to
  /// an edge that would clip an outside ring, such as list rows.
  final bool focusInset;

  /// Whether focus highlights it like hover instead of drawing a ring, for
  /// items navigated with arrow keys, like menu items.
  final bool focusAsHighlight;

  final bool fadeWhenDisabled;

  /// Whether it accepts input. When false, it draws in its unpressed state.
  final bool pressable;

  /// The states to draw, provided by the enclosing control. See
  /// [KSurface.part].
  final Set<WidgetState>? states;

  final bool selected;
  final FocusNode? focusNode;
  final bool autofocus;

  /// See [KPressable.takesFocus].
  final bool takesFocus;

  /// The screen reader label, replacing what [child] provides.
  final String? semanticLabel;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final bool semanticsButton;
  final bool? semanticsToggled;

  /// Whether it's checked, as announced to screen readers: an item selected for
  /// a bulk action.
  final bool? semanticsChecked;
  final SemanticsRole? semanticsRole;

  /// See [KPressable.semanticsValue].
  final String? semanticsValue;

  /// See [KPressable.focusableWhenDisabled].
  final bool focusableWhenDisabled;

  /// See [KPressable.semanticsHint].
  final String? semanticsHint;

  /// Whether to expand to the density's minimum hit size. See [KPressable].
  final bool enlargeHitArea;

  @override
  Widget build(BuildContext context) {
    if (states case final states?) return _face(context, states);
    if (!pressable) {
      return Semantics(
        container: true,
        selected: selected ? true : null,
        child: _face(context, {if (selected) WidgetState.selected}),
      );
    }
    return KPressable(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      autofocus: autofocus,
      takesFocus: takesFocus,
      semanticLabel: semanticLabel,
      semanticIdentifier: semanticIdentifier,
      semanticsButton: semanticsButton,
      semanticsToggled: semanticsToggled,
      semanticsChecked: semanticsChecked,
      semanticsRole: semanticsRole,
      semanticsValue: semanticsValue,
      focusableWhenDisabled: focusableWhenDisabled,
      semanticsHint: semanticsHint,
      enlargeHitArea: enlargeHitArea,
      builder: _face,
    );
  }

  Widget _face(BuildContext context, Set<WidgetState> given) {
    final colors = KlakuTheme.of(context).colors;
    final motion = KMotion.of(context);
    final states = focusAsHighlight && given.isFocused
        ? {...given.where((s) => s != WidgetState.focused), WidgetState.hovered}
        : given;
    final ink = inkFor?.call(states) ?? this.ink ?? colors.ink;
    final Color fill;
    if (fillFor case final fillFor?) {
      fill = fillFor(states);
    } else {
      final base = color ?? const Color(0x00000000);
      final under = states.isSelected ? (selectedColor ?? Color.alphaBlend(ink.withValues(alpha: 0.1), base)) : base;
      fill = Color.alphaBlend(colors.stateLayer(states, on: ink), under);
    }

    Widget face = AnimatedContainer(
      duration: motion.fast,
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      alignment: alignment,
      decoration:
          decoration?.call(fill, states) ?? BoxDecoration(color: fill, borderRadius: borderRadius, border: border),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink),
        child: IconTheme.merge(
          data: IconThemeData(color: ink),
          child: child,
        ),
      ),
    );
    if (fadeWhenDisabled) face = Opacity(opacity: states.isDisabled ? 0.4 : 1, child: face);
    face = KFocusRing(
      visible: states.isFocused,
      inset: focusInset,
      radius: focusInset && decoration != null ? Radius.zero : borderRadius.topLeft,
      child: face,
    );
    if (pressScale case final scale?) {
      face = AnimatedScale(
        scale: states.contains(WidgetState.pressed) ? scale : 1,
        duration: motion.fast,
        curve: KMotion.enter,
        child: face,
      );
    }
    return face;
  }
}
