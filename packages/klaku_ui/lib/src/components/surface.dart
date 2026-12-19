import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';

/// Builds a pressable's decoration from the [fill] its [states] come to,
/// for a shape a [BoxDecoration] cannot draw, such as a list row's strip and
/// rule, or a swatch's ring when chosen. The decoration must lerp to one
/// built again from another fill.
typedef KSurfaceDecoration = Decoration Function(Color fill, Set<WidgetState> states);

/// A colour for the states a surface is in.
typedef KStateColor = Color Function(Set<WidgetState> states);

/// Something pressed, as it looks: the layer every Klaku control that is a
/// patch of colour draws with. A button, a list row, a tile, a checkbox's
/// box, a menu item are each one of these with what is their own added.
///
/// It is filled with [color], or nothing, and written on in [ink]: text and
/// icons inside take it unless they say otherwise. Hovered or pressed it is
/// washed with its ink ([KColors.stateLayer]); [selected], it is tinted with
/// its ink, or filled with [selectedColor]. Where the fill or ink is more
/// than that, [fillFor] and [inkFor] give them for each set of states, as a
/// close button that turns red does.
///
/// The keyboard rings it, outside its edge or, where [focusInset], inside;
/// or, where [focusAsHighlight], lights it as hovering does, as a menu's
/// items are lit as the arrow keys move through them. Disabled it is faded
/// to 40%, unless [fadeWhenDisabled] is off. Where [pressScale] is given,
/// pressing presses it in to that scale.
///
/// Its behaviour is [KPressable]'s: tap, click, Enter and Space, Tab, a
/// right click or long press for a menu, and semantics. Given [states], it
/// takes no input and draws for those: a part of a larger control, such as
/// a checkbox's box, which its label presses too. When [pressable] is off it
/// draws for [selected] alone: a row that is only read.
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

  /// A surface that is part of a larger control: drawn for [states], which
  /// that control's [KPressable] gives, and taking no input of its own.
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

  /// The fill; none when null.
  final Color? color;

  /// What is written on it; the theme's ink when null.
  final Color? ink;

  /// The fill when [selected]; [color] tinted with [ink] when null.
  final Color? selectedColor;

  /// The fill for each set of states, in place of [color], [selectedColor]
  /// and the wash.
  final KStateColor? fillFor;

  /// The ink for each set of states, in place of [ink].
  final KStateColor? inkFor;

  /// An edge, as an outlined button has.
  final BoxBorder? border;

  final BorderRadius borderRadius;

  /// A decoration of its own in place of the fill, [border] and
  /// [borderRadius].
  final KSurfaceDecoration? decoration;

  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry? alignment;

  /// How far pressing presses it in, as a tile is: 0.97. None when null.
  final double? pressScale;

  /// Whether the focus ring is drawn inside its edge, for a surface that
  /// fills to an edge that would clip a ring outside, such as a list row.
  final bool focusInset;

  /// Whether focus lights it as hovering does, rather than ringing it: for
  /// items moved through with the arrow keys, as a menu's are.
  final bool focusAsHighlight;

  final bool fadeWhenDisabled;

  /// Whether it takes input at all. Off, it draws as it would, unpressed.
  final bool pressable;

  /// The states to draw for, given by the control this is part of; see
  /// [KSurface.part].
  final Set<WidgetState>? states;

  final bool selected;
  final FocusNode? focusNode;
  final bool autofocus;

  /// See [KPressable.takesFocus].
  final bool takesFocus;

  /// What a screen reader says, in place of what [child] says.
  final String? semanticLabel;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final bool semanticsButton;
  final bool? semanticsToggled;

  /// Whether it is ticked, as a screen reader hears it: a thing chosen to
  /// act on with others.
  final bool? semanticsChecked;
  final SemanticsRole? semanticsRole;

  /// See [KPressable.semanticsValue].
  final String? semanticsValue;

  /// See [KPressable.focusableWhenDisabled].
  final bool focusableWhenDisabled;

  /// See [KPressable.semanticsHint].
  final String? semanticsHint;

  /// Whether to grow to the density's least hit size; see [KPressable].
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
