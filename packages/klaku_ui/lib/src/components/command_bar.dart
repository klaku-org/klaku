import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'tooltip.dart';

/// A strip of commands along the foot of a window or screen, after Metro's
/// app bar: each an icon with its label under it, set to the end, with a
/// hairline above. Labels show, unlike Metro's, since an icon alone is a
/// guess.
///
/// [children] are usually [KCommandButton]s, one of them perhaps a menu's
/// anchor.
class KCommandBar extends StatelessWidget {
  const KCommandBar({required this.children, this.alignment = MainAxisAlignment.end, super.key});

  final List<Widget> children;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.colors.rule))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: KSpace.s4),
        child: Row(mainAxisAlignment: alignment, children: children),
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
    this.tooltip,
    this.shortcut,
    this.selected = false,
    this.focusNode,
    super.key,
  });

  final IconData icon;
  final String label;

  /// Says more than the label, on hover and to a screen reader: `New note`.
  final String? tooltip;

  /// Shown in the tooltip: `Ctrl N`.
  final String? shortcut;

  final VoidCallback? onPressed;
  final bool selected;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final compact = theme.density == KDensity.compact;
    final button = KPressable(
      onPressed: onPressed,
      selected: selected,
      focusNode: focusNode,
      semanticLabel: tooltip,
      builder: (context, states) => KFocusRing(
        visible: states.isFocused,
        child: Opacity(
          opacity: states.isDisabled ? 0.4 : 1,
          child: AnimatedContainer(
            duration: KMotion.of(context).fast,
            constraints: BoxConstraints(minWidth: compact ? 56 : 64),
            height: compact ? 42 : 52,
            padding: const EdgeInsets.symmetric(horizontal: KSpace.s8),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                colors.stateLayer(states, on: colors.ink),
                states.isSelected ? colors.ink.withValues(alpha: 0.1) : const Color(0x00000000),
              ),
              borderRadius: const BorderRadius.all(KRadius.control),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: compact ? 17 : 20, color: colors.ink),
                const SizedBox(height: 3),
                Text(label, maxLines: 1, style: theme.typography.micro.copyWith(color: colors.ink)),
              ],
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? button : KTooltip(message: tooltip!, shortcut: shortcut, child: button);
  }
}
