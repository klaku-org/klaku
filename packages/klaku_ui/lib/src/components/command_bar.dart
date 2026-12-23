import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../interaction/async_press.dart';
import '../theme/theme.dart';
import 'button.dart';
import 'disabled.dart';
import 'fold.dart';
import 'running_dots.dart';
import 'surface.dart';
import 'tooltip.dart';

/// A bar of commands along the bottom of a window or screen, within thumb
/// reach: each an icon with its label below it, aligned to the end, with a
/// hairline above. Labels are always shown, since an icon alone is a guess.
///
/// [children] are usually [KCommandButton]s, possibly including a menu anchor.
/// When they don't all fit, the last ones fold into a More menu instead of
/// being clipped, so list the most important first.
///
/// {@category Layout}
class KCommandBar extends StatelessWidget {
  const KCommandBar({required this.children, this.alignment = MainAxisAlignment.end, super.key});

  final List<Widget> children;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.colors.rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: KSpace.s4),
        // Where they do not all fit, the last fold into a menu: foldCommands.
        child: LayoutBuilder(
          builder: (context, constraints) =>
              Row(mainAxisAlignment: alignment, children: foldCommands(context, children, constraints.maxWidth)),
        ),
      ),
    );
  }
}

/// A command in a [KCommandBar]: an icon above its [label]. Labels are
/// lowercase, like other chrome text.
///
/// {@category Layout}
class KCommandButton extends StatelessWidget {
  const KCommandButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.tooltip,
    this.shortcut,
    this.selected = false,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final IconData icon;
  final String label;

  /// More detail than the label, shown on hover and to screen readers, e.g.
  /// `New note`.
  final String? tooltip;

  /// A keyboard shortcut shown in the tooltip, localized, e.g. `Ctrl+N` or
  /// `Strg+N`.
  final SingleActivator? shortcut;

  /// Called on press; null disables the button. See [KButton.onPressed] for
  /// long-running actions; running dots replace the icon.
  final KPressCallback? onPressed;

  /// Why the button is disabled, while [onPressed] is null. See
  /// [KButton.disabledReason].
  final String? disabledReason;

  final bool selected;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final icon = Icon(this.icon, size: theme.density.iconSize, color: colors.ink);
    return KAsyncPress(
      onPressed: onPressed,
      builder: (context, onPressed, busy) {
        final button = KSurface(
          semanticIdentifier: semanticIdentifier,
          semanticsValue: busy ? KLocalizations.of(context).working : null,
          onPressed: onPressed,
          focusableWhenDisabled: disabledReason != null,
          semanticsHint: onPressed == null ? disabledReason : null,
          selected: selected,
          focusNode: focusNode,
          semanticLabel: tooltip,
          constraints: BoxConstraints(minWidth: KCommandSizes.minWidth(theme.density)),
          height: KCommandSizes.height(theme.density),
          padding: const EdgeInsets.symmetric(horizontal: KSpace.s8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              busy ? busyOver(icon, colors.ink) : icon,
              const SizedBox(height: KSpace.s4),
              Text(label, maxLines: 1, style: theme.typography.micro.copyWith(color: colors.ink)),
            ],
          ),
        );
        if (onPressed == null && disabledReason != null) return whyDisabled(disabledReason, button);
        return tooltip == null ? button : KTooltip(message: tooltip!, shortcut: shortcut, child: button);
      },
    );
  }
}

/// Command button sizes at a density: the icon-over-label height, and the
/// minimum width that keeps a row of them even.
///
/// {@category Layout}
abstract final class KCommandSizes {
  static double height(KDensity density) => density == KDensity.compact ? 44 : 52;
  static double minWidth(KDensity density) => density == KDensity.compact ? 56 : 64;
}
