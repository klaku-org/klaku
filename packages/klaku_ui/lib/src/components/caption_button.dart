import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../theme/theme.dart';
import 'surface.dart';
import 'tooltip.dart';

/// What a [KCaptionButton] does to its window.
enum KCaption {
  minimize(KIcons.minus),
  maximize(KIcons.square),
  close(KIcons.x);

  const KCaption(this.icon);

  final IconData icon;

  /// Its name, in the app's language.
  String labelIn(KLocalizations words) => switch (this) {
        minimize => words.minimize,
        maximize => words.maximize,
        close => words.close,
      };
}

/// A window's minimize, maximize or close, for a window that draws its own
/// frame, after Windows' caption buttons: a full-bleed backplate 46px wide,
/// set flush into the window's top corner, the close one red under the
/// pointer. See https://learn.microsoft.com/windows/apps/design/basics/titlebar-design.
///
/// Put it in the corner itself, with no margin: the window's edge is its
/// edge. [corner] rounds its outer corner to match a window that has rounded
/// corners. On a coloured window, set it on the window's tone ([KTone]),
/// and its glyph and washes follow.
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

  /// The strip it fills the height of: [titleBarHeight] by default.
  final double height;

  final Radius corner;

  /// Windows' caption button: 46px wide, in a title bar 32px tall, its glyph
  /// 16px.
  static const width = 46.0;
  static const titleBarHeight = 32.0;
  static const glyphSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final ink = colors.ink;
    final close = caption == KCaption.close;
    bool lit(Set<WidgetState> states) => close && (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed));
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
