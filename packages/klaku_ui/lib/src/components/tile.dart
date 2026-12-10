import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../foundation/swatches.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'tooltip.dart';

/// How much of a [KTileGrid] a tile takes, in its cells: Metro's four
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

/// A tile a [KTileGrid] can place: a widget that says how many cells it
/// takes.
abstract interface class KGridTile implements Widget {
  KTileSize get size;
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
class KTile extends StatelessWidget implements KGridTile {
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

  /// How much of a [KTileGrid] it takes; nothing outside one.
  @override
  final KTileSize size;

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
    final motion = KMotion.of(context);
    final paper = swatch?.paper ?? color ?? theme.colors.surfaceSunken;
    final ink = swatch?.ink ?? this.ink ?? theme.colors.ink;

    return KPressable(
      onPressed: onPressed,
      onLongPress: onLongPress,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      enlargeHitArea: false,
      semanticLabel: label,
      builder: (context, states) {
        final fill = Color.alphaBlend(
          theme.colors.stateLayer(states, on: ink),
          states.isSelected ? Color.alphaBlend(ink.withValues(alpha: 0.1), paper) : paper,
        );
        return AnimatedScale(
          scale: states.contains(WidgetState.pressed) ? 0.97 : 1,
          duration: motion.fast,
          curve: KMotion.enter,
          child: KFocusRing(
            visible: states.isFocused,
            child: AnimatedContainer(
              duration: motion.fast,
              decoration: BoxDecoration(color: fill, borderRadius: const BorderRadius.all(KRadius.control)),
              padding: padding,
              child: DefaultTextStyle(
                style: theme.typography.body.copyWith(color: ink),
                child: IconTheme(data: IconThemeData(color: ink, size: theme.density.iconSize), child: child),
              ),
            ),
          ),
        );
      },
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
class KAppTile extends StatelessWidget implements KGridTile {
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

  @override
  final KTileSize size;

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

/// Tiles laid on a grid of square cells, [columns] across, packed as Metro
/// packed them: each tile goes in the first place it fits, reading across
/// and then down, so four small tiles fill the gap beside a medium one.
///
/// The cells are as wide as the grid allows. They are square, and the grid
/// as tall as its tiles need, as a start screen that scrolls wants; or, when
/// [fill], the rows share the height the grid is given, as a keypad under a
/// display wants. Tiles keep the order they are given for the keyboard and a
/// screen reader.
class KTileGrid extends StatelessWidget {
  const KTileGrid({required this.tiles, this.columns = 4, this.gap = KTileGap.open, this.fill = false, super.key});

  final List<KGridTile> tiles;
  final int columns;

  /// Between cells, across and down: a [KTileGap].
  final double gap;

  /// Whether the rows share the height the grid is given, rather than each
  /// being as tall as a cell is wide. The grid must then be given a height.
  final bool fill;

  /// Where each of [sizes] goes, as (column, row) of its top-left cell, on a
  /// grid [columns] wide.
  static List<(int, int)> place(List<KTileSize> sizes, {int columns = 4}) {
    final taken = <(int, int)>{};
    final places = <(int, int)>[];
    for (final size in sizes) {
      final width = math.min(size.columns, columns);
      for (var row = 0;; row++) {
        final column = _firstFree(taken, row, width, size.rows, columns);
        if (column == null) continue;
        for (var y = row; y < row + size.rows; y++) {
          for (var x = column; x < column + width; x++) {
            taken.add((x, y));
          }
        }
        places.add((column, row));
        break;
      }
    }
    return places;
  }

  static int? _firstFree(Set<(int, int)> taken, int row, int width, int height, int columns) {
    for (var column = 0; column + width <= columns; column++) {
      var free = true;
      for (var y = row; free && y < row + height; y++) {
        for (var x = column; free && x < column + width; x++) {
          if (taken.contains((x, y))) free = false;
        }
      }
      if (free) return column;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final places = place([for (final tile in tiles) tile.size], columns: columns);
    var rows = 0;
    for (final (i, (_, row)) in places.indexed) {
      rows = math.max(rows, row + tiles[i].size.rows);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = (constraints.maxWidth - gap * (columns - 1)) / columns;
        assert(!fill || constraints.hasBoundedHeight, 'A KTileGrid that fills must be given a height.');
        final rowHeight = fill && rows > 0 ? (constraints.maxHeight - gap * (rows - 1)) / rows : cell;
        double across(int cells) => cells * cell + (cells - 1) * gap;
        double down(int cells) => cells * rowHeight + (cells - 1) * gap;
        return SizedBox(
          width: constraints.maxWidth,
          height: rows == 0 ? 0 : down(rows),
          child: Stack(
            children: [
              for (final (i, (column, row)) in places.indexed)
                PositionedDirectional(
                  start: column * (cell + gap),
                  top: row * (rowHeight + gap),
                  width: across(math.min(tiles[i].size.columns, columns)),
                  height: down(tiles[i].size.rows),
                  child: tiles[i],
                ),
            ],
          ),
        );
      },
    );
  }
}
