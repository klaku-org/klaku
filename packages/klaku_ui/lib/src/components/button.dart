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

/// A [KButton]'s purpose, which decides its visual weight.
///
/// {@category Buttons and inputs}
enum KButtonVariant {
  /// The main action here: filled with the accent. At most one visible at a
  /// time.
  primary,

  /// Any other action: outlined.
  secondary,

  /// The lowest emphasis: text only, for a command among others.
  ghost,

  /// A destructive action: filled with the danger color. Used in place of a
  /// primary button.
  danger,
}

/// A button with a text label, and an optional leading [icon].
///
/// {@category Buttons and inputs}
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

  /// Called on press; null disables the button. If it returns a future, the
  /// button stays busy until it completes: further presses are ignored, and
  /// after [KMotion.busyDelay] running dots replace the label ([KAsyncPress]).
  final KPressCallback? onPressed;

  /// Why the button is disabled, while [onPressed] is null. Shown as its
  /// tooltip, so pointer, long-press and screen reader users can find it, and
  /// the button stays a Tab stop for keyboard users
  /// ([KPressable.focusableWhenDisabled]). A disabled control that can't
  /// explain why leaves people guessing.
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

/// An icon-only button. [tooltip] labels it, on hover and for screen readers,
/// so it's required.
///
/// Square, with no fill until hovered. [selected] leaves an overlay in its own
/// color, for a toggle that's on or a menu that's open. On a colored surface
/// set as a tone ([KTone]), its icon and overlays use that surface's colors.
///
/// [primary] fills it with the accent, for the screen's main create action
/// (New, Add). At most one visible at a time, like a primary [KButton].
///
/// {@category Buttons and inputs}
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

  /// A keyboard shortcut shown in the tooltip, localized, e.g. `Ctrl+N` or
  /// `Strg+N`.
  final SingleActivator? shortcut;

  /// Called on press; null disables the button. See [KButton.onPressed] for
  /// long-running actions.
  final KPressCallback? onPressed;

  /// Why the button is disabled, while [onPressed] is null: shown in its
  /// tooltip in place of its name. See [KButton.disabledReason].
  final String? disabledReason;
  final bool selected;

  /// Whether it's filled with the accent, as the screen's main create action.
  final bool primary;
  final FocusNode? focusNode;
  final bool autofocus;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// How far an icon button's icon is inset from its edge at [context]'s
  /// density: the offset to apply so the icon lines up with an edge.
  static double opticalInset(BuildContext context) {
    final density = KlakuTheme.of(context).density;
    final width = math.max(density.minHitSize, _width(density));
    return (width - density.iconSize) / 2;
  }

  /// An icon button's height at [context]'s density, including its hit area.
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
