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

/// A strip of commands along the foot of a window or screen, after Metro's
/// app bar: each an icon with its label under it, set to the end, with a
/// hairline above. Labels show, unlike Metro's, since an icon alone is a
/// guess.
///
/// [children] are usually [KCommandButton]s, one of them perhaps a menu's
/// anchor. Where they do not all fit, the last fold into a "more" menu,
/// rather than being clipped: list the most important first.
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

/// A command in a [KCommandBar]: an icon over its [label]. Labels are
/// lower case, as the chrome's words are.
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

  /// Says more than the label, on hover and to a screen reader: `New note`.
  final String? tooltip;

  /// Shown in the tooltip, in the app's language: `Ctrl+N`, `Strg+N`.
  final SingleActivator? shortcut;

  /// Null disables it. See [KButton.onPressed] for one that takes a while:
  /// dots run in place of its icon.
  final KPressCallback? onPressed;

  /// Why it is disabled, while [onPressed] is null. See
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

/// A command button's sizes, at a density: its icon over its label, and the
/// least width that keeps a row of them even.
abstract final class KCommandSizes {
  static double height(KDensity density) => density == KDensity.compact ? 44 : 52;
  static double minWidth(KDensity density) => density == KDensity.compact ? 56 : 64;
}
