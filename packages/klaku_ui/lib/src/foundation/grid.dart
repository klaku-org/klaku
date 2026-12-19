import 'package:flutter/widgets.dart';

import 'metrics.dart';

/// The layout grid every screen is set on: [columns] across, [gutter]
/// between them, [margin] from the window's edge to the first; and under
/// everything a [baseline] of 4px that line heights, row heights and space
/// all fall on, so words in neighbouring columns share their lines.
///
/// The columns follow the width: 4 on a phone or a narrow window, 8 on a
/// tablet or a half screen, 12 wider. The gutter is 8px on a phone or a
/// narrow window and 16px wider, and the margin is always two gutters: one
/// spacing, doubled at the window's edge, so a screen's frame and the gaps
/// inside it read as one measure. Tiles are set on the same grid: their gap
/// is the gutter, and the frame around a list of them the margin.
@immutable
class KLayoutGrid {
  const KLayoutGrid({required this.columns, required this.gutter, required this.margin});

  /// The rhythm under everything: every line height and every row's height
  /// is a whole number of it.
  static const baseline = KSpace.s4;

  /// A gutter for the parts of one instrument, such as a keypad's keys, set
  /// close so they read as one block.
  static const tight = KSpace.s4;

  /// Where the column count steps up.
  static const medium = 600.0;
  static const expanded = 1024.0;

  final int columns;

  /// Between columns, and between tiles.
  final double gutter;

  /// From the window's edge to the first column: where a title and a row's
  /// words start.
  final double margin;

  /// The grid for a window [width] wide.
  factory KLayoutGrid.forWidth(double width) {
    final gutter = width < medium ? KSpace.s8 : KSpace.s16;
    return KLayoutGrid(columns: width < medium ? 4 : (width < expanded ? 8 : 12), gutter: gutter, margin: gutter * 2);
  }

  /// The narrowest a screen is laid out for, 240px: narrower, it keeps this
  /// width and scrolls, rather than squeeze its words.
  static const narrowest = 240.0;

  /// The grid for content [width] wide, inside the margins. Breakpoints are
  /// compared with the width the margins included, so content gets the grid
  /// its window would.
  factory KLayoutGrid.forContent(double width) {
    final narrow = KLayoutGrid.forWidth(0);
    return width + 2 * narrow.margin < medium
        ? narrow
        : KLayoutGrid.forWidth(width + 2 * KLayoutGrid.forWidth(medium).margin);
  }

  /// The grid for the room [context] is laid out in: the nearest
  /// [KLayoutScope]'s, which every app sets at its root and a window or a
  /// pane may set again for itself; the screen's where there is none.
  static KLayoutGrid of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_KLayoutGridScope>()?.grid ??
      KLayoutGrid.forWidth(MediaQuery.sizeOf(context).width);

  /// How wide one column is, in content [width] wide inside the margins.
  double columnWidth(double width) => (width - gutter * (columns - 1)) / columns;

  /// How wide [n] columns and the gutters between them are.
  double span(int n, double width) => n * columnWidth(width) + (n - 1) * gutter;

  /// [value] rounded up to the baseline.
  static double snap(double value) => (value / baseline).ceil() * baseline;

  @override
  bool operator ==(Object other) =>
      other is KLayoutGrid && other.columns == columns && other.gutter == gutter && other.margin == margin;

  @override
  int get hashCode => Object.hash(columns, gutter, margin);

  @override
  String toString() => 'KLayoutGrid($columns columns, gutter $gutter, margin $margin)';
}

/// Lays [child] out on the grid for the width it is given, as a container
/// query does on the web: a note's window on the web demo's desk, a pane of
/// a split view and a tiled window each get the grid for their own width,
/// not the screen's. [KLayoutGrid.of] reads it.
///
/// Every app has one at its root ([KlakuDefaults]); set another where a
/// part of the screen is laid out as a screen of its own.
class KLayoutScope extends StatelessWidget {
  const KLayoutScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _KLayoutGridScope(
      // Unbounded, as in a horizontal scroll: the screen's.
      grid: KLayoutGrid.forWidth(constraints.hasBoundedWidth ? constraints.maxWidth : MediaQuery.sizeOf(context).width),
      child: child,
    ),
  );
}

/// Sets [child]'s content no wider than [maxWidth], centred in what it is
/// given: on a wide window the content keeps a measure the eye can take in, and
/// the room either side is margin.
///
/// It widens the grid's [KLayoutGrid.margin] rather than boxing [child] in,
/// so what reads the margin (a [KPageTitle], a [KTable]'s rows, the padding
/// round a board) lines up on the column, while a scroll view still spans
/// the width and scrolls under a pointer anywhere across it. A window's bar
/// stays outside it, across the whole width.
class KMeasure extends StatelessWidget {
  const KMeasure({required this.child, this.maxWidth = defaultMaxWidth, super.key});

  final Widget child;

  /// The widest the content between the margins is.
  final double maxWidth;

  /// About seven of a board's 110px cells and their gaps, or a table whose
  /// name column still reads as one with the columns at its end.
  static const defaultMaxWidth = 880.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.hasBoundedWidth ? constraints.maxWidth : MediaQuery.sizeOf(context).width;
      final grid = KLayoutGrid.forWidth(width);
      final centred = (width - maxWidth) / 2;
      return _KLayoutGridScope(
        grid: KLayoutGrid(
          columns: grid.columns,
          gutter: grid.gutter,
          margin: centred > grid.margin ? centred : grid.margin,
        ),
        child: child,
      );
    },
  );
}

class _KLayoutGridScope extends InheritedWidget {
  const _KLayoutGridScope({required this.grid, required super.child});

  final KLayoutGrid grid;

  @override
  bool updateShouldNotify(_KLayoutGridScope oldWidget) => grid != oldWidget.grid;
}
