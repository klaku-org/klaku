import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../app/app.dart';
import '../foundation/metrics.dart';
import '../theme/clear_window.dart';
import '../theme/theme.dart';
import '../theme/transparency.dart';

/// A picture behind a whole screen, as a phone's home or a desktop has:
/// [image] covering it, under [child], which draws no background of its own
/// where the picture should show (a [KPage] with a clear `background`).
///
/// The page's colour lies over the picture's top and foot, a sixth of it
/// each, and fades to nothing a quarter further in, so the words there (a
/// time, a search) stay readable over any picture; what is in the middle
/// draws on its own fills: tiles, which turn to stained glass over it where
/// transparency is on ([KTransparency]), their swatch over the picture
/// blurred. Over pages swiped between, the picture is a little wider than
/// the screen and moves by [position], slower than the pages, as Windows
/// Phone's start background and Android's homes do. With no [image], the
/// page's colour alone.
class KWallpaper extends StatelessWidget {
  const KWallpaper({required this.child, this.image, this.position = 0, super.key});

  final ImageProvider? image;

  /// How far across its pages the screen is, from 0, the first, to 1, the
  /// last.
  final double position;

  final Widget child;

  /// How much wider than the screen the picture is, to move behind pages.
  static const drift = 0.15;

  /// How much of the page's colour lies over the picture at the very top
  /// and foot.
  static const veil = 0.85;

  /// Whether a surface here may let the picture show through: there is one
  /// behind it, and transparency is on ([KTransparency]).
  static bool showsThrough(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Picture>() != null && KTransparency.of(context);

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final image = this.image;
    if (image == null) return ColoredBox(color: colors.background, child: child);
    final motion = KMotion.of(context);
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final across = position.clamp(0.0, 1.0);
    final cover = colors.background.withValues(alpha: veil);
    final clear = colors.background.withValues(alpha: 0);
    return ColoredBox(
      color: colors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final extra = box.maxWidth * drift;
              // Moved, the picture's painting runs past the screen, which
              // a stack does not clip by itself.
              return ClipRect(
                child: Transform.translate(
                  offset: Offset(-(ltr ? across : 1 - across) * extra, 0),
                  // Drawn once, and only moved as the pages are swiped.
                  child: RepaintBoundary(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: box.maxWidth + extra,
                      maxWidth: box.maxWidth + extra,
                      child: Image(
                        image: image,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        // A new picture takes the old one's place, with no gap.
                        gaplessPlayback: true,
                        // A picture that cannot be read: the page's colour.
                        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                        frameBuilder: (context, child, frame, sync) => sync
                            ? child
                            : AnimatedOpacity(
                                opacity: frame == null ? 0 : 1,
                                duration: motion.standard,
                                curve: KMotion.enter,
                                child: child,
                              ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [cover, cover, clear, clear, cover, cover],
                  stops: const [0, 0.15, 0.4, 0.6, 0.85, 1],
                ),
              ),
            ),
          ),
          // Every frosted surface over the picture shares one look at it.
          _Picture(child: BackdropGroup(child: child)),
        ],
      ),
    );
  }
}

/// Says a [KWallpaper]'s picture is behind: what a [KFrosted] frosts.
class _Picture extends InheritedWidget {
  const _Picture({required super.child});

  @override
  bool updateShouldNotify(_Picture oldWidget) => false;
}

/// A surface over a [KWallpaper]'s picture, frosted: the picture blurred
/// behind it, and the page's colour over that so words on it read, after
/// Fluent's acrylic; a page to read, such as every app on a home.
///
/// In a window that is clear ([KApp.seeThrough]) and over no picture, it
/// lets the desktop behind the window through instead, more of the page's
/// colour over it: Flutter cannot see behind the window to blur it, so that
/// is the compositor's to do, and not every compositor does.
///
/// Solid, the page's colour, where there is nothing behind it to show, or
/// where surfaces may not be see-through ([KTransparency]): the person's
/// choice, and high contrast. Its colour is the ground it is on: in a
/// [KTone], that tone's.
///
/// The blur is worked out again each frame what is behind moves, as the
/// picture does while pages are swiped: real work for a phone's GPU.
class KFrosted extends StatelessWidget {
  const KFrosted({required this.child, super.key});

  final Widget child;

  /// How far the picture is blurred, as a Gaussian's sigma.
  static const blur = 24.0;

  /// How much of the page's colour lies over the blurred picture.
  static const tint = 0.6;

  /// How much of the page's colour lies over the desktop behind a clear
  /// window, which may not be blurred at all.
  static const windowTint = 0.8;

  @override
  Widget build(BuildContext context) {
    final background = KlakuTheme.of(context).colors.background;
    if (KWallpaper.showsThrough(context)) {
      return glass(
        child: ColoredBox(
          color: background.withValues(alpha: tint),
          child: child,
        ),
      );
    }
    if (ClearWindow.of(context) && KTransparency.of(context)) {
      return ColoredBox(
        color: background.withValues(alpha: windowTint),
        child: child,
      );
    }
    return ColoredBox(color: background, child: child);
  }

  /// [child], a see-through fill and what is on it, over the picture behind
  /// it blurred, within [borderRadius]: for a surface of its own that lets
  /// the picture through, as a tile does, where [KWallpaper.showsThrough].
  static Widget glass({required Widget child, BorderRadius borderRadius = BorderRadius.zero}) => ClipRRect(
    borderRadius: borderRadius,
    child: BackdropFilter.grouped(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: child,
    ),
  );
}
