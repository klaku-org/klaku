import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../app/app.dart';
import '../foundation/metrics.dart';
import '../theme/clear_window.dart';
import '../theme/theme.dart';
import '../theme/transparency.dart';

/// An image behind a whole screen, as on a phone's home screen or a desktop:
/// [image] covering it, under [child], which must not draw a background where
/// the image should show (e.g. a [KPage] with a transparent `background`).
///
/// The page color overlays the top and bottom sixth of the image, fading out a
/// quarter further in, so text there (a time, a search bar) stays readable over
/// any image. Content in the middle draws on its own fills: tiles, which become
/// stained glass over the image when transparency is on ([KTransparency]),
/// their swatch over a blurred image. Behind swiped pages, the image is
/// slightly wider than the screen and moves with [position], slower than the
/// pages, for a parallax effect. Without an [image], only the page color is
/// shown.
///
/// {@category Layout}
class KWallpaper extends StatelessWidget {
  const KWallpaper({required this.child, this.image, this.position = 0, super.key});

  final ImageProvider? image;

  /// How far across its pages the screen is scrolled, from 0 (the first) to 1
  /// (the last).
  final double position;

  final Widget child;

  /// How much wider than the screen the image is, for parallax behind pages.
  static const drift = 0.15;

  /// The opacity of the page color over the image at the very top and bottom.
  static const veil = 0.85;

  /// Whether a surface here may let the wallpaper show through: there's a
  /// wallpaper behind it and transparency is on ([KTransparency]).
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

/// Marks that a [KWallpaper] image is behind, for [KFrosted] to frost.
class _Picture extends InheritedWidget {
  const _Picture({required super.child});

  @override
  bool updateShouldNotify(_Picture oldWidget) => false;
}

/// A frosted surface over a [KWallpaper]: the image blurred behind it, with the
/// page color over that so text on it is readable. For readable pages, such as
/// every app over a home screen.
///
/// In a transparent window ([KApp.seeThrough]) with no wallpaper, it lets the
/// desktop behind the window show through instead, with more of the page color
/// over it. Flutter can't see behind the window to blur it, so blurring is up
/// to the compositor, and not every compositor does it.
///
/// Solid page color where there's nothing behind to show, or where translucency
/// is off ([KTransparency]): by user preference, or in high contrast. Its color
/// matches the background it's on; inside a [KTone], that tone's.
///
/// The blur is recomputed every frame that the content behind it moves, as when
/// the wallpaper shifts while swiping pages, which is real work for a phone's
/// GPU.
///
/// {@category Layout}
class KFrosted extends StatelessWidget {
  const KFrosted({required this.child, super.key});

  final Widget child;

  /// The blur strength, as a Gaussian sigma.
  static const blur = 24.0;

  /// The opacity of the page color over the blurred image.
  static const tint = 0.6;

  /// The opacity of the page color over the desktop behind a transparent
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

  /// Draws [child] (a translucent fill and its content) over the blurred
  /// wallpaper behind it, clipped to [borderRadius]. For standalone surfaces
  /// that let the wallpaper through, like tiles, where
  /// [KWallpaper.showsThrough].
  static Widget glass({required Widget child, BorderRadius borderRadius = BorderRadius.zero}) => ClipRRect(
    borderRadius: borderRadius,
    child: BackdropFilter.grouped(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: child,
    ),
  );
}
