import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../interaction/async_press.dart';
import '../theme/theme.dart';
import 'disabled.dart';
import 'running_dots.dart';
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
    this.disabledReason,
    this.variant = KButtonVariant.secondary,
    this.icon,
    this.focusNode,
    this.autofocus = false,
    this.takesFocus = true,
    this.semanticIdentifier,
    super.key,
  });

  final String label;

  /// Null disables it. A future returned keeps the button busy until it
  /// completes: another press does nothing, and past [KMotion.busyDelay]
  /// running dots stand in for its words ([KAsyncPress]).
  final KPressCallback? onPressed;

  /// Why it is disabled, while [onPressed] is null: its tooltip, so a
  /// pointer, a long press and a screen reader find it, and it stays a Tab
  /// stop to be found by the keyboard ([KPressable.focusableWhenDisabled]).
  /// A disabled control that cannot say why leaves a person guessing.
  final String? disabledReason;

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
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon case final icon?) ...[
          Icon(icon, color: ink, size: density.iconSize),
          const SizedBox(width: KSpace.s8),
        ],
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.label.copyWith(color: ink),
        ),
      ],
    );
    return KAsyncPress(
      onPressed: onPressed,
      builder: (context, onPressed, busy) => whyDisabled(
        onPressed == null ? disabledReason : null,
        KSurface(
          onPressed: onPressed,
          focusNode: focusNode,
          autofocus: autofocus,
          takesFocus: takesFocus,
          focusableWhenDisabled: disabledReason != null,
          semanticsHint: onPressed == null ? disabledReason : null,
          semanticIdentifier: semanticIdentifier,
          semanticsValue: busy ? KLocalizations.of(context).working : null,
          color: fill,
          ink: ink,
          border: edge == null ? null : Border.all(color: edge),
          height: density.controlHeight,
          padding: EdgeInsets.symmetric(horizontal: density == KDensity.compact ? KSpace.s12 : KSpace.s16),
          child: busy ? busyOver(content, ink) : content,
        ),
      ),
    );
  }
}

/// A button that is an icon alone. [tooltip] names it, on hover and to a
/// screen reader, so it is required.
///
/// Square, with no fill until hovered. [selected] leaves a wash of its own
/// colour on it, for a toggle that is on or a menu that is open. On a
/// coloured surface, set on its tone ([KTone]), its icon and washes are
/// that surface's.
///
/// [primary] fills it with the accent: the one thing a screen makes, New
/// or Add, at most one in view, as a primary [KButton] is.
class KIconButton extends StatelessWidget {
  const KIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.disabledReason,
    this.shortcut,
    this.selected = false,
    this.primary = false,
    this.focusNode,
    this.autofocus = false,
    this.semanticIdentifier,
    super.key,
  });

  final IconData icon;
  final String tooltip;

  /// Shown in the tooltip, in the app's language: `Ctrl+N`, `Strg+N`.
  final SingleActivator? shortcut;

  /// Null disables it. See [KButton.onPressed] for one that takes a while.
  final KPressCallback? onPressed;

  /// Why it is disabled, while [onPressed] is null: shown in its tooltip
  /// in place of its name. See [KButton.disabledReason].
  final String? disabledReason;
  final bool selected;

  /// Filled with the accent: the screen's one thing to make.
  final bool primary;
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
    final ink = primary ? colors.onAccent : colors.ink;
    final icon = Icon(this.icon, color: ink, size: density.iconSize);
    return KAsyncPress(
      onPressed: onPressed,
      builder: (context, onPressed, busy) => KTooltip(
        message: onPressed == null ? disabledReason ?? tooltip : tooltip,
        shortcut: onPressed == null && disabledReason != null ? null : shortcut,
        child: KSurface(
          onPressed: onPressed,
          focusableWhenDisabled: disabledReason != null,
          semanticsHint: onPressed == null ? disabledReason : null,
          selected: selected,
          focusNode: focusNode,
          autofocus: autofocus,
          semanticLabel: tooltip,
          semanticIdentifier: semanticIdentifier,
          semanticsValue: busy ? KLocalizations.of(context).working : null,
          ink: ink,
          color: primary ? colors.accent : null,
          width: _width(density),
          height: density.iconButtonSize,
          child: busy ? busyOver(icon, ink) : icon,
        ),
      ),
    );
  }
}
