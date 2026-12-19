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

/// How much of a [KGrid] a tile spans, in its cells: Metro's four
/// sizes. A medium tile is two cells square, and four small ones fill the
/// room of one.
enum KTileSize {
  small(1, 1),
  medium(2, 2),
  wide(4, 2),
  large(4, 4);

  const KTileSize(this.columns, this.rows);

  final int columns;
  final int rows;
}

/// A flat block of colour to press: the shape everything tiled is made of.
/// A key on a keypad, a folder, an app on a start screen ([KAppTile]).
///
/// It is set on [swatch]'s paper, or on the sunken surface without one
/// ([KTone]): what is in it, text, icons, a button, is drawn in that
/// ground's colours without being told. It has no layout of its own:
/// [child] fills it, inside [padding].
///
/// Pressing washes it with its ink and presses it in a little; the keyboard
/// rings it; [selected] tints it with its ink. A right click or long press
/// asks [onContextMenu] for a menu. A screen reader hears a button, named by
/// [label] when given, or by what [child] says.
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

  /// The swatch it is coloured with; the sunken surface when null.
  final KSwatchName? swatch;

  /// What a screen reader says, in place of what [child] says.
  final String? label;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  /// How much of a [KGrid] it spans; nothing outside one.
  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  final EdgeInsetsGeometry padding;
  final VoidCallback? onPressed;

  /// A long press or a long click: something the tile does when held, such
  /// as a key that clears when held. Takes the place of [onContextMenu]'s
  /// long press under a finger.
  final VoidCallback? onLongPress;

  /// A right click or long press; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// Whether it is ticked, while things are being chosen to act on
  /// together: a box in its top corner, empty or ticked. No box when null,
  /// as when nothing is being chosen.
  final bool? checked;

  final FocusNode? focusNode;

  /// How much of its swatch lies over the picture, as stained glass.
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

/// An app, a place, a note to open, as a [KTile]: Metro's tile, with what
/// has been learned since.
///
/// [label] sits at its foot, on the left, as Metro set it, on every size: a
/// small tile's [icon] moves to its top corner to leave the room, and its
/// name is a size smaller, on two lines where it has two words, where
/// Metro's small tiles had no name and left it to be guessed.
///
/// [icon], or [image] for another app's, sits in the middle of the tile.
///
/// [child] is what the tile shows live, in place of the icon: the next thing
/// on a calendar, a note's first lines, what is playing. It is updated in
/// place; a tile never flips or slides to show something new, which in
/// Metro drew the eye to every tile at once. [count] is a number of new
/// things, set large and light at the top end, as Metro did.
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

  /// Its colour; where null, the swatch nearest its icon's colour
  /// ([KPictureSwatch]), stone till that is known and where it has no
  /// picture.
  final KSwatchName? swatch;

  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  final IconData? icon;

  /// An icon as a picture, in place of [icon]: another app's. Where it is
  /// one colour, as an app's themed icon is, [tintImage] writes it in the
  /// tile's ink, so it joins the family; off, it is shown as it ships.
  final ImageProvider? image;
  final bool tintImage;

  /// The picture its colour is taken from where it has no [swatch]: [image]
  /// when null. Where [image] is a one-colour layer, the icon in colour.
  final ImageProvider? colourImage;

  /// A number of new things, such as unread messages; none when null or zero.
  final int? count;

  /// What the tile shows live, in place of [icon], on any size but small.
  final Widget? child;

  final VoidCallback? onPressed;

  /// A right click or long press; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;

  /// See [KTile.checked].
  final bool? checked;

  final FocusNode? focusNode;

  /// The icon's size for a tile of [size]: large enough to read across a
  /// room on a small tile, and kept modest on a big one, where the room is
  /// for what it shows.
  static double iconSizeFor(KTileSize size) => switch (size) {
    KTileSize.small => 24,
    KTileSize.medium || KTileSize.wide => 32,
    KTileSize.large => 40,
  };

  /// A small tile's name: the caption's size at the label's weight, so it
  /// holds on stained glass.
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

/// An app's icon on its swatch, small and square, for where the app is a
/// row rather than a tile: a list of apps, a search result. The glyph or
/// picture is drawn as [KAppTile] draws it.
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
