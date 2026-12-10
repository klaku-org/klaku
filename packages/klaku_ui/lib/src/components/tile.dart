import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../foundation/swatches.dart';
import '../theme/theme.dart';
import 'grid.dart';
import 'surface.dart';
import 'tooltip.dart';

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
/// It is filled with [swatch]'s paper, or with [color], or with the sunken
/// surface when given neither, and what is in it is written in the matching
/// ink. It has no layout of its own: [child] fills it, inside [padding].
///
/// Pressing washes it with its ink and presses it in a little; the keyboard
/// rings it; [selected] tints it with its ink. A right click or long press
/// asks [onContextMenu] for a menu. A screen reader hears a button, named by
/// [label] when given, or by what [child] says.
class KTile extends StatelessWidget implements KGridItem {
  const KTile({
    required this.child,
    this.swatch,
    this.color,
    this.ink,
    this.label,
    this.size = KTileSize.medium,
    this.padding = EdgeInsets.zero,
    this.onPressed,
    this.onLongPress,
    this.onContextMenu,
    this.selected = false,
    this.focusNode,
    super.key,
  }) : assert(swatch == null || (color == null && ink == null), 'A tile takes a swatch or a colour, not both.');

  final Widget child;

  /// The colour it is filled with and written on in.
  final KSwatch? swatch;

  /// A fill of its own, for a tile not coloured by a swatch, with [ink] to
  /// write on it. Take both from the theme.
  final Color? color;
  final Color? ink;

  /// What a screen reader says, in place of what [child] says.
  final String? label;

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
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final ink = swatch?.ink ?? this.ink ?? theme.colors.ink;
    return KSurface(
      color: swatch?.paper ?? color ?? theme.colors.surfaceSunken,
      ink: ink,
      onPressed: onPressed,
      onLongPress: onLongPress,
      onContextMenu: onContextMenu,
      pressable: onPressed != null || onLongPress != null || onContextMenu != null,
      selected: selected,
      focusNode: focusNode,
      semanticLabel: label,
      enlargeHitArea: false,
      padding: padding,
      pressScale: 0.97,
      child: DefaultTextStyle(
        style: theme.typography.body.copyWith(color: ink),
        child: IconTheme.merge(data: IconThemeData(size: theme.density.iconSize), child: child),
      ),
    );
  }
}

/// An app, a place, a note to open, as a [KTile]: Metro's tile, with what
/// has been learned since.
///
/// [label] sits at its foot, on the left, as Metro set it. A small tile has
/// no room for the label, so shows only [icon], and is named by a tooltip,
/// as an icon button is.
///
/// [child] is what the tile shows live, in place of the icon: the next thing
/// on a calendar, a note's first lines, what is playing. It is updated in
/// place; a tile never flips or slides to show something new, which in
/// Metro drew the eye to every tile at once. [count] is a number of new
/// things, set large and light at the top end, as Metro did.
class KAppTile extends StatelessWidget implements KGridItem {
  const KAppTile({
    required this.label,
    required this.swatch,
    this.size = KTileSize.medium,
    this.icon,
    this.count,
    this.child,
    this.onPressed,
    this.onContextMenu,
    this.selected = false,
    this.focusNode,
    super.key,
  });

  final String label;
  final KSwatch swatch;

  final KTileSize size;

  @override
  int get columnSpan => size.columns;

  @override
  int get rowSpan => size.rows;

  final IconData? icon;

  /// A number of new things, such as unread messages; none when null or zero.
  final int? count;

  /// What the tile shows live, in place of [icon], on any size but small.
  final Widget? child;

  final VoidCallback? onPressed;

  /// A right click or long press; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  final bool selected;
  final FocusNode? focusNode;

  /// The icon's size for a tile of [size]: large enough to read across a
  /// room on a small tile, and kept modest on a big one, where the room is
  /// for what it shows.
  static double iconSizeFor(KTileSize size) => switch (size) {
        KTileSize.small => 24,
        KTileSize.medium || KTileSize.wide => 32,
        KTileSize.large => 40,
      };

  @override
  Widget build(BuildContext context) {
    final typography = KlakuTheme.of(context).typography;
    final small = size == KTileSize.small;
    final count = (this.count ?? 0) > 0 ? this.count : null;
    final live = small ? null : child;
    final foot = small ? 0.0 : (typography.label.fontSize ?? 14) * (typography.label.height ?? 1.25) + KSpace.s8;

    final tile = KTile(
      swatch: swatch,
      size: size,
      label: count == null ? label : '$label, $count new',
      padding: EdgeInsets.all(small ? KSpace.s8 : KSpace.s12),
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      child: IconTheme.merge(
        data: IconThemeData(size: iconSizeFor(size)),
        child: Stack(
          children: [
            if (live != null)
              Positioned.fill(bottom: foot, child: ClipRect(child: live))
            else if (icon case final icon?)
              Positioned.fill(bottom: foot, child: Center(child: Icon(icon))),
            if (count != null)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Text('$count', style: (small ? typography.headline : typography.title).copyWith(color: swatch.ink, height: 1)),
              ),
            if (!small)
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: typography.label.copyWith(color: swatch.ink)),
              ),
          ],
        ),
      ),
    );
    return small ? KTooltip(message: label, child: tile) : tile;
  }
}

