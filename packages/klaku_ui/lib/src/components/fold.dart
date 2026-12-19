import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'command_bar.dart';
import 'menu.dart';

/// [children] of a row of commands, as many as fit in [width] and the rest
/// in a "more" menu at the end, which they keep their icon, label,
/// shortcut and reason in: a row of commands never clips, as Metro's app
/// bar never did. Flutter's `OverflowBar` stacks what does not fit; a bar
/// of commands folds it away instead.
///
/// Only [KCommandButton]s fold, from the last: list the most important
/// first. Anything else, such as a menu of the app's own, stays, and is
/// counted a command button wide.
List<Widget> foldCommands(BuildContext context, List<Widget> children, double width) {
  if (!width.isFinite) return children;
  final theme = KlakuTheme.of(context);
  final density = theme.density;
  final least = KCommandSizes.minWidth(density);
  final scaler = MediaQuery.textScalerOf(context);
  double widthOf(Widget child) {
    if (child is! KCommandButton) return least;
    final painter = TextPainter(
      text: TextSpan(text: child.label, style: theme.typography.micro),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final width = painter.width + KSpace.s8 * 2;
    painter.dispose();
    return width < least ? least : width;
  }

  final widths = [for (final child in children) widthOf(child)];
  if (widths.fold(0.0, (a, b) => a + b) <= width) return children;

  // Fold from the last command, until what is left and the "more" fit.
  final folded = <int>{};
  var used = widths.fold(0.0, (a, b) => a + b) + least;
  for (var i = children.length - 1; i >= 0 && used > width; i--) {
    if (children[i] is! KCommandButton) continue;
    folded.add(i);
    used -= widths[i];
  }
  final words = KLocalizations.of(context);
  final menu = [
    for (final i in folded.toList().reversed)
      if (children[i] case final KCommandButton command)
        KMenuItem(
          label: command.tooltip ?? command.label,
          icon: command.icon,
          shortcut: command.shortcut,
          disabledReason: command.disabledReason,
          semanticIdentifier: command.semanticIdentifier,
          onPressed: command.onPressed == null ? null : () => command.onPressed!(),
        ),
  ];
  return [
    for (final (i, child) in children.indexed)
      if (!folded.contains(i)) child,
    KMenuAnchor(
      alignEnd: true,
      items: menu,
      builder: (context, controller, _) => KCommandButton(
        icon: KIcons.ellipsis,
        label: words.more,
        selected: controller.isOpen,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    ),
  ];
}
