import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../theme/theme.dart';
import 'surface.dart';
import 'tooltip.dart';

/// The action a [KCaptionButton] performs on its window.
///
/// {@category Window}
enum KCaption {
  minimize(KIcons.minus),
  maximize(KIcons.square),
  close(KIcons.x);

  const KCaption(this.icon);

  final IconData icon;

  /// The action's localized name.
  String labelIn(KLocalizations words) => switch (this) {
    minimize => words.minimize,
    maximize => words.maximize,
    close => words.close,
  };
}

/// A window's minimize, maximize or close button, for windows that draw their
/// own frame, matching Windows' caption button metrics: a full-bleed backplate
/// 46px wide, flush in the window's top corner, with the close button turning
/// red on hover. See
/// https://learn.microsoft.com/windows/apps/design/basics/titlebar-design.
///
/// Place it in the corner with no margin: the window's edge is its edge.
/// [corner] rounds its outer corner to match a window with rounded corners. On
/// a colored window, set it on the window's tone ([KTone]) so its glyph and
/// overlays follow.
///
/// {@category Window}
class KCaptionButton extends StatelessWidget {
  const KCaptionButton({
    required this.caption,
    required this.onPressed,
    this.height = titleBarHeight,
    this.corner = Radius.zero,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final KCaption caption;
  final VoidCallback? onPressed;

  /// The height of the strip it fills. Defaults to [titleBarHeight].
  final double height;

  final Radius corner;

  /// Windows' caption button metrics: 46px wide, in a 32px title bar, with a
  /// 16px glyph.
  static const width = 46.0;
  static const titleBarHeight = 32.0;
  static const glyphSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final ink = colors.ink;
    final close = caption == KCaption.close;
    bool lit(Set<WidgetState> states) =>
        close && (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed));
    return KTooltip(
      message: caption.labelIn(KLocalizations.of(context)),
      child: KSurface(
        semanticIdentifier: semanticIdentifier,
        onPressed: onPressed,
        semanticLabel: caption.labelIn(KLocalizations.of(context)),
        enlargeHitArea: false,
        fadeWhenDisabled: false,
        focusInset: true,
        // The close goes red under the pointer, as Windows' does; the others
        // are washed.
        fillFor: (states) => !lit(states)
            ? colors.stateLayer(states, on: ink)
            : states.contains(WidgetState.pressed)
            ? Color.alphaBlend(colors.onDanger.withValues(alpha: 0.15), colors.danger)
            : colors.danger,
        inkFor: (states) => lit(states) ? colors.onDanger : ink,
        borderRadius: BorderRadius.only(topRight: corner),
        width: width,
        height: height,
        child: Icon(caption.icon, size: glyphSize),
      ),
    );
  }
}
