import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/colors.dart';
import '../foundation/metrics.dart';
import '../foundation/typography.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'grid.dart';
import 'picture_swatch.dart';
import 'surface.dart';
import 'tick.dart';
import 'wallpaper.dart';

/// How many [KGrid] cells a tile spans, in four sizes. A medium tile is two
/// cells square, the space of four small ones.
///
/// {@category Tiles}
enum KTileSize {
  small(1, 1),
  medium(2, 2),
  wide(4, 2),
  large(4, 4);

  const KTileSize(this.columns, this.rows);

  final int columns;
  final int rows;
}

/// A flat, pressable block of color: the base shape of everything tiled, e.g. a
/// keypad key, a folder, or an app on a home screen ([KAppTile]).
///
/// Set on [swatch]'s paper, or on the sunken surface without one ([KTone]), so
/// its content (text, icons, a button) automatically uses that background's
/// colors. It has no layout of its own: [child] fills it, inside [padding].
///
/// Pressing adds an overlay in its ink and scales it down slightly; keyboard
/// focus draws a ring; [selected] tints it with its ink. Right-click or
/// long-press requests a menu from [onContextMenu]. Screen readers announce it
/// as a button labelled by [label] if given, otherwise by [child]'s semantics.
///
/// {@category Tiles}
class KTile extends StatelessWidget implements KGridItem {
  const KTile({
    required this.child,
    this.swatch,
    this.label,
    this.semanticIdentifier,
    this.size = KTileSize.medium,
    this.padding = EdgeInsets.zero,
    this.onPressed,
    this.onLongPress,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    super.key,
  });

  final Widget child;

  /// The swatch it's colored with, or the sunken surface when null.
  final KSwatchName? swatch;

  /// The screen reader label, replacing [child]'s semantics.
  final String? label;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// How many [KGrid] cells it spans. Ignored outside a grid.
  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;

  /// Called on long-press or long-click, for an action on hold, such as a key
  /// that clears when held. Replaces [onContextMenu]'s long-press on touch.
  final VoidCallback? onLongPress;

  /// Called on right-click or long-press, with the position in global
  /// coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// Whether it's checked during multi-selection, shown as a checkbox in its
  /// top corner. No checkbox when null, i.e. when not in selection mode.
  final bool? checked;

  final FocusNode? focusNode;

  /// The opacity of the swatch over the wallpaper, for the stained glass
  /// effect.
  static const stained = 0.5;

  @override
  Widget build(BuildContext context) => switch (swatch) {
    null => KTone.sunken(fill: false, child: Builder(builder: _face)),
    final swatch => KTone.swatch(swatch, fill: false, child: Builder(builder: _face)),
  };

  Widget _face(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final ink = theme.colors.ink;
    // Over a wallpaper, with transparency on, stained glass: its swatch over
    // the picture blurred, as Windows 10's tiles were over the start
    // background.
    final glass = KWallpaper.showsThrough(context);
    Widget face = KSurface(
      color: glass ? theme.colors.background.withValues(alpha: stained) : theme.colors.background,
      onPressed: onPressed,
      onLongPress: onLongPress,
      onContextMenu: onContextMenu,
      pressable: onPressed != null || onLongPress != null || onContextMenu != null,
      selected: selected,
      focusNode: focusNode,
      semanticLabel: label,
      semanticIdentifier: semanticIdentifier,
      semanticsChecked: this.checked,
      enlargeHitArea: false,
      padding: padding,
      pressScale: 0.97,
      child: DefaultTextStyle(
        style: theme.typography.body.copyWith(color: ink),
        child: IconTheme.merge(
          data: IconThemeData(size: theme.density.iconSize),
          child: child,
        ),
      ),
    );
    if (glass) face = KFrosted.glass(borderRadius: const BorderRadius.all(KRadius.control), child: face);
    final checked = this.checked;
    if (checked == null) return face;
    // In the tile's top corner, over what it shows, on the tile's own ground.
    return Stack(
      children: [
        Positioned.fill(child: face),
        PositionedDirectional(
          top: KSpace.s8,
          end: KSpace.s8,
          child: IgnorePointer(child: Tick(checked: checked)),
        ),
      ],
    );
  }
}

/// An app, place or note to open, as a [KTile].
///
/// [label] sits at the bottom left at every size. On a small tile, [icon] moves
/// to the top corner to make room, and the name is one size smaller, wrapping
/// to two lines if it has two words, rather than being omitted.
///
/// [icon], or [image] for another app's icon, is centred in the tile.
///
/// [child] is live content shown instead of the icon: the next calendar event,
/// a note's first lines, what's playing. It updates in place; tiles never flip
/// or slide to show new content, which would draw attention to every tile at
/// once. [count] is a number of new items, shown large and light at the top
/// end.
///
/// {@category Tiles}
class KAppTile extends StatelessWidget implements KGridItem {
  const KAppTile({
    required this.label,
    this.swatch,
    this.size = KTileSize.medium,
    this.icon,
    this.image,
    this.tintImage = true,
    this.colourImage,
    this.count,
    this.child,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.checked,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final String label;

  /// The tile color. When null, uses the swatch closest to its icon's color
  /// ([KPictureSwatch]), or stone until that's known or if there's no image.
  final KSwatchName? swatch;

  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  final IconData? icon;

  /// An icon image to use instead of [icon], e.g. another app's. If it's
  /// single-color, like a themed app icon, [tintImage] draws it in the tile's
  /// ink so it matches the family; otherwise it's shown as-is.
  final ImageProvider? image;
  final bool tintImage;

  /// The image the tile color is derived from when there's no [swatch].
  /// Defaults to [image]; when [image] is a single-color layer, the full-color
  /// icon.
  final ImageProvider? colourImage;

  /// A count of new items, such as unread messages. Hidden when null or zero.
  final int? count;

  /// Live content shown instead of [icon], on any size except small.
  final Widget? child;

  final VoidCallback? onPressed;

  /// Called on right-click or long-press, with the position in global
  /// coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// See [KTile.checked].
  final bool? checked;

  final FocusNode? focusNode;

  /// The icon size for a tile of [size]: large enough to see across a room on a
  /// small tile, and modest on large tiles, where the space is for content.
  static double iconSizeFor(KTileSize size) => switch (size) {
    KTileSize.small => 24,
    KTileSize.medium || KTileSize.wide => 32,
    KTileSize.large => 40,
  };

  /// A small tile's name style: caption size at label weight, so it stays
  /// legible on stained glass.
  static TextStyle smallName(KTypography typography) =>
      typography.caption.copyWith(fontWeight: typography.label.fontWeight);

  @override
  Widget build(BuildContext context) => switch (swatch) {
    final swatch? => _tile(context, swatch),
    null => KPictureSwatchBuilder(picture: colourImage ?? image, builder: _tile),
  };

  Widget _tile(BuildContext context, KSwatchName swatch) {
    final theme = KlakuTheme.of(context);
    final typography = theme.typography;
    final ink = theme.swatches[swatch].ink;
    final small = size == KTileSize.small;
    // While being chosen the tick has the count's corner.
    final count = checked == null && (this.count ?? 0) > 0 ? this.count : null;
    final live = small ? null : child;
    final foot = (typography.label.fontSize ?? 14) * (typography.label.height ?? 1.25) + KSpace.s8;
    // A small tile's mark sits at its top start, over its name; a bigger
    // one's in the room above the name.
    Widget place(Widget mark) => small
        ? PositionedDirectional(top: 0, start: 0, child: mark)
        : Positioned.fill(
            bottom: foot,
            child: Center(child: mark),
          );

    final tile = KTile(
      semanticIdentifier: semanticIdentifier,
      swatch: swatch,
      size: size,
      label: count == null ? label : KLocalizations.of(context).withNew(label, count),
      padding: EdgeInsets.all(small ? KSpace.s8 : KSpace.s12),
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      selected: selected,
      checked: checked,
      focusNode: focusNode,
      child: IconTheme.merge(
        data: IconThemeData(size: iconSizeFor(size)),
        child: Stack(
          children: [
            if (live != null)
              Positioned.fill(
                bottom: foot,
                child: ClipRect(child: live),
              )
            else if (image case final image?)
              place(_picture(image, ink))
            else if (icon case final icon?)
              place(Icon(icon)),
            if (count != null)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Text(
                  '$count',
                  style: (small ? typography.headline : typography.title).copyWith(color: ink, height: 1),
                ),
              ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: Text(
                label,
                maxLines: small ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: (small ? smallName(typography) : typography.label).copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
    return tile;
  }

  Widget _picture(ImageProvider image, Color ink) {
    final side = iconSizeFor(size);
    final picture = Image(image: image, width: side, height: side, fit: BoxFit.contain, excludeFromSemantics: true);
    return tintImage ? ColorFiltered(colorFilter: ColorFilter.mode(ink, BlendMode.srcIn), child: picture) : picture;
  }
}

/// An app's icon on its swatch, small and square, for places where the app is a
/// row rather than a tile: an app list, a search result. The glyph or image is
/// drawn as [KAppTile] draws it.
///
/// {@category Tiles}
class KAppIcon extends StatelessWidget {
  const KAppIcon({this.swatch, this.icon, this.image, this.tintImage = true, this.colourImage, super.key})
    : assert(icon != null || image != null, 'An app icon needs an icon or a picture.');

  /// See [KAppTile.swatch].
  final KSwatchName? swatch;
  final IconData? icon;
  final ImageProvider? image;
  final bool tintImage;

  /// See [KAppTile.colourImage].
  final ImageProvider? colourImage;

  @override
  Widget build(BuildContext context) => switch (swatch) {
    final swatch? => _icon(context, swatch),
    null => KPictureSwatchBuilder(picture: colourImage ?? image, builder: _icon),
  };

  Widget _icon(BuildContext context, KSwatchName name) {
    final theme = KlakuTheme.of(context);
    final density = theme.density;
    final swatch = theme.swatches[name];
    // Twice its glyph, which a row sets: a control's height beside a name
    // in a row of two lines, larger beside a large one.
    final glyph = IconTheme.of(context).size ?? density.iconSize;
    final side = glyph * 2;
    final Widget mark;
    if (image case final image?) {
      final picture = Image(image: image, width: glyph, height: glyph, fit: BoxFit.contain, excludeFromSemantics: true);
      mark = tintImage
          ? ColorFiltered(colorFilter: ColorFilter.mode(swatch.ink, BlendMode.srcIn), child: picture)
          : picture;
    } else {
      mark = Icon(icon, size: glyph, color: swatch.ink);
    }
    return Container(
      width: side,
      height: side,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: swatch.paper, borderRadius: const BorderRadius.all(KRadius.control)),
      child: mark,
    );
  }
}
