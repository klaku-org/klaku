import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'surface.dart';
import 'tooltip.dart';

/// What a [KButton] is for, which sets how loud it is.
enum KButtonVariant {
  /// The one thing to do here: filled with the accent. At most one in view.
  primary,

  /// Anything else: outlined.
  secondary,

  /// The least: words alone, for a command among others.
  ghost,

  /// What destroys: filled with danger. Used where the primary would be.
  danger,
}

/// A button with words, and an icon before them if [icon] is given.
class KButton extends StatelessWidget {
  const KButton({
    required this.label,
    required this.onPressed,
    this.variant = KButtonVariant.secondary,
    this.icon,
    this.focusNode,
    this.autofocus = false,
    this.takesFocus = true,
    this.semanticIdentifier,
    super.key,
  });

  final String label;

  /// Null disables it.
  final VoidCallback? onPressed;

  final KButtonVariant variant;
  final IconData? icon;
  final FocusNode? focusNode;
  final bool autofocus;

  /// See [KPressable.takesFocus].
  final bool takesFocus;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final (Color fill, Color ink, Color? edge) = switch (variant) {
      KButtonVariant.primary => (colors.accent, colors.onAccent, null),
      KButtonVariant.danger => (colors.danger, colors.onDanger, null),
      KButtonVariant.secondary => (const Color(0x00000000), colors.ink, colors.ruleStrong),
      KButtonVariant.ghost => (const Color(0x00000000), colors.ink, null),
    };
    return KSurface(
      onPressed: onPressed,
      focusNode: focusNode,
      autofocus: autofocus,
      takesFocus: takesFocus,
      semanticIdentifier: semanticIdentifier,
      color: fill,
      ink: ink,
      border: edge == null ? null : Border.all(color: edge),
      height: density.controlHeight,
      padding: EdgeInsets.symmetric(horizontal: density == KDensity.compact ? KSpace.s12 : KSpace.s16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, color: ink, size: density.iconSize),
            const SizedBox(width: KSpace.s8),
          ],
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.label.copyWith(color: ink)),
        ],
      ),
    );
  }
}

/// A button that is an icon alone. [tooltip] names it, on hover and to a
/// screen reader, so it is required.
///
/// Square, with no fill until hovered. [selected] leaves a wash of its own
/// colour on it, for a toggle that is on or a menu that is open. [color] is
/// the icon's, for a button on a coloured surface; the washes follow it.
class KIconButton extends StatelessWidget {
  const KIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.shortcut,
    this.selected = false,
    this.color,
    this.focusNode,
    this.autofocus = false,
    this.semanticIdentifier,
    super.key,
  });

  final IconData icon;
  final String tooltip;

  /// Shown in the tooltip: `Ctrl N`.
  final String? shortcut;

  final VoidCallback? onPressed;
  final bool selected;
  final Color? color;
  final FocusNode? focusNode;
  final bool autofocus;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// How far an icon button's icon sits in from its edge, at the density of
  /// [context]: what to hang it out by so the icon lines up with an edge.
  static double opticalInset(BuildContext context) {
    final density = KlakuTheme.of(context).density;
    final width = math.max(density.minHitSize, _width(density));
    return (width - density.iconSize) / 2;
  }

  /// How tall an icon button is at the density of [context], its hit area
  /// included.
  static double heightOf(BuildContext context) {
    final density = KlakuTheme.of(context).density;
    return math.max(density.minHitSize, density.iconButtonSize);
  }

  static double _width(KDensity density) => density.iconButtonSize + (density == KDensity.compact ? 4 : 0);

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final ink = color ?? colors.ink;
    return KTooltip(
      message: tooltip,
      shortcut: shortcut,
      child: KSurface(
        onPressed: onPressed,
        selected: selected,
        focusNode: focusNode,
        autofocus: autofocus,
        semanticLabel: tooltip,
        semanticIdentifier: semanticIdentifier,
        ink: ink,
        width: _width(density),
        height: density.iconButtonSize,
        child: Icon(icon, color: ink, size: density.iconSize),
      ),
    );
  }
}
