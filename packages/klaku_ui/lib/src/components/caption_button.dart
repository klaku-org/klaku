import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'tooltip.dart';

/// What a [KCaptionButton] does to its window.
enum KCaption {
  minimize(KIcons.minus, 'Minimize'),
  maximize(KIcons.square, 'Maximize'),
  close(KIcons.x, 'Close');

  const KCaption(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// A window's minimize, maximize or close, for a window that draws its own
/// frame, after Windows' caption buttons: a full-bleed backplate 46px wide,
/// set flush into the window's top corner, the close one red under the
/// pointer. See https://learn.microsoft.com/windows/apps/design/basics/titlebar-design.
///
/// Put it in the corner itself, with no margin: the window's edge is its
/// edge. [corner] rounds its outer corner to match a window that has rounded
/// corners. [color] is the glyph's, for a window on a coloured surface.
class KCaptionButton extends StatelessWidget {
  const KCaptionButton({
    required this.caption,
    required this.onPressed,
    this.height = 32,
    this.corner = Radius.zero,
    this.color,
    super.key,
  });

  final KCaption caption;
  final VoidCallback? onPressed;

  /// The strip it fills the height of: 32px, Windows' title bar, by default.
  final double height;

  final Radius corner;
  final Color? color;

  static const width = 46.0;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final ink = color ?? colors.ink;
    final close = caption == KCaption.close;
    return KTooltip(
      message: caption.label,
      child: KPressable(
        onPressed: onPressed,
        semanticLabel: caption.label,
        enlargeHitArea: false,
        builder: (context, states) {
          final lit = states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed);
          final Color fill = close && lit
              ? (states.contains(WidgetState.pressed) ? Color.alphaBlend(colors.onDanger.withValues(alpha: 0.15), colors.danger) : colors.danger)
              : colors.stateLayer(states, on: ink);
          return KFocusRing(
            visible: states.isFocused,
            inset: true,
            radius: Radius.zero,
            child: AnimatedContainer(
              duration: KMotion.of(context).fast,
              width: width,
              height: height,
              decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.only(topRight: corner)),
              child: Icon(caption.icon, size: 16, color: close && lit ? colors.onDanger : ink),
            ),
          );
        },
      ),
    );
  }
}
