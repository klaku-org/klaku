import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';

/// Builds a pressable's decoration from the [fill] its states come to, for a
/// shape a [BoxDecoration] cannot draw, such as a list row's strip and rule.
/// The decoration must lerp to one built again from another fill.
typedef KSurfaceDecoration = Decoration Function(Color fill);

/// Something pressed, as it looks: the layer every Klaku control that is a
/// patch of colour draws with. A button, an icon button, a list row and a
/// tile are each one of these with what is their own added.
///
/// It is filled with [color], or nothing, and written on in [ink]: text and
/// icons inside take it unless they say otherwise. Hovered or pressed it is
/// washed with its ink ([KColors.stateLayer]); [selected], it is tinted with
/// its ink, or filled with [selectedColor]. The keyboard rings it, outside
/// its edge or, where [focusInset], inside. Disabled it is faded to 40%,
/// unless [fadeWhenDisabled] is off. Where [pressScale] is given, pressing
/// presses it in to that scale.
///
/// Its behaviour is [KPressable]'s: tap, click, Enter and Space, Tab, a
/// right click or long press for a menu, and semantics. When [pressable] is
/// off it draws the same, for [selected] alone, and takes no input: a row
/// that is only read.
class KSurface extends StatelessWidget {
  const KSurface({
    required this.child,
    required this.onPressed,
    this.onLongPress,
    this.onContextMenu,
    this.color,
    this.ink,
    this.selectedColor,
    this.border,
    this.borderRadius = const BorderRadius.all(KRadius.control),
    this.decoration,
    this.width,
    this.height,
    this.constraints,
    this.padding,
    this.pressScale,
    this.focusInset = false,
    this.fadeWhenDisabled = true,
    this.pressable = true,
    this.selected = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.semanticsButton = true,
    this.semanticsToggled,
    this.enlargeHitArea = true,
    super.key,
  });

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

  /// How far pressing presses it in, as a tile is: 0.97. None when null.
  final double? pressScale;

  /// Whether the focus ring is drawn inside its edge, for a surface that
  /// fills to an edge that would clip a ring outside, such as a list row.
  final bool focusInset;

  final bool fadeWhenDisabled;

  /// Whether it takes input at all. Off, it draws as it would, unpressed.
  final bool pressable;

  final bool selected;
  final FocusNode? focusNode;
  final bool autofocus;

  /// What a screen reader says, in place of what [child] says.
  final String? semanticLabel;
  final bool semanticsButton;
  final bool? semanticsToggled;

  /// Whether to grow to the density's least hit size; see [KPressable].
  final bool enlargeHitArea;

  @override
  Widget build(BuildContext context) {
    if (!pressable) {
      return Semantics(container: true, selected: selected ? true : null, child: _face(context, {if (selected) WidgetState.selected}));
    }
    return KPressable(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: semanticLabel,
      semanticsButton: semanticsButton,
      semanticsToggled: semanticsToggled,
      enlargeHitArea: enlargeHitArea,
      builder: _face,
    );
  }

  Widget _face(BuildContext context, Set<WidgetState> states) {
    final colors = KlakuTheme.of(context).colors;
    final motion = KMotion.of(context);
    final ink = this.ink ?? colors.ink;
    final base = color ?? const Color(0x00000000);
    final under = states.isSelected ? (selectedColor ?? Color.alphaBlend(ink.withValues(alpha: 0.1), base)) : base;
    final fill = Color.alphaBlend(colors.stateLayer(states, on: ink), under);

    Widget face = AnimatedContainer(
      duration: motion.fast,
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      decoration: decoration?.call(fill) ?? BoxDecoration(color: fill, borderRadius: borderRadius, border: border),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink),
        child: IconTheme.merge(data: IconThemeData(color: ink), child: child),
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
      face = AnimatedScale(scale: states.contains(WidgetState.pressed) ? scale : 1, duration: motion.fast, curve: KMotion.enter, child: face);
    }
    return face;
  }
}
