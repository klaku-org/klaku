import 'package:flutter/widgets.dart';

import 'metrics.dart';

/// The layout grid every screen is laid out on: [columns] across, [gutter]
/// between them, and [margin] from the window edge to the first column.
/// Underneath is a 4px [baseline] that all line heights, row heights and
/// spacing are multiples of, so text in neighbouring columns shares baselines.
///
/// The column count follows the width: 4 on a phone or narrow window, 8 on a
/// tablet or half-screen window, 12 wider. The gutter is 8px on a phone or
/// narrow window and 16px wider, and the margin is always two gutters, so a
/// screen's edges and its internal gaps read as one measure. Tiles use the same
/// grid: their gap is the gutter, and the padding around a list of them is the
/// margin.
///
/// {@category Theme}
@immutable
class KLayoutGrid {
  const KLayoutGrid({required this.columns, required this.gutter, required this.margin});

  /// The base rhythm: every line height and row height is a multiple of it.
  static const baseline = KSpace.s4;

  /// A narrow gutter for parts of one control, such as a keypad's keys, set
  /// close so they read as one block.
  static const tight = KSpace.s4;

  /// The widths at which the column count increases.
  static const medium = 600.0;
  static const expanded = 1024.0;

  final int columns;

  /// The gap between columns, and between tiles.
  final double gutter;

  /// The space from the window edge to the first column, where titles and row
  /// text start.
  final double margin;

  /// The grid for a window [width] wide.
  factory KLayoutGrid.forWidth(double width) {
    final gutter = width < medium ? KSpace.s8 : KSpace.s16;
    return KLayoutGrid(columns: width < medium ? 4 : (width < expanded ? 8 : 12), gutter: gutter, margin: gutter * 2);
  }

  /// The minimum width a screen is laid out for, 240px. Narrower, it keeps this
  /// width and scrolls instead of squeezing its text.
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

  /// The grid for [context]'s layout area: the nearest [KLayoutScope]'s (every
  /// app sets one at its root, and windows or panes can set their own), or the
  /// screen's if there is none.
  static KLayoutGrid of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_KLayoutGridScope>()?.grid ??
      KLayoutGrid.forWidth(MediaQuery.sizeOf(context).width);

  /// The width of one column, for content [width] wide inside the margins.
  double columnWidth(double width) => (width - gutter * (columns - 1)) / columns;

  /// The width of [n] columns plus the gutters between them.
  double span(int n, double width) => n * columnWidth(width) + (n - 1) * gutter;

  /// [value] rounded up to the next baseline multiple.
  static double snap(double value) => (value / baseline).ceil() * baseline;

  @override
  bool operator ==(Object other) =>
      other is KLayoutGrid && other.columns == columns && other.gutter == gutter && other.margin == margin;

  @override
  int get hashCode => Object.hash(columns, gutter, margin);

  @override
  String toString() => 'KLayoutGrid($columns columns, gutter $gutter, margin $margin)';
}

/// Lays out [child] on the grid for its own available width, like a CSS
/// container query: a note window on the web demo's desk, a split-view pane and
/// a tiled window each get the grid for their width, not the screen's. Read
/// with [KLayoutGrid.of].
///
/// Every app has one at its root ([KlakuDefaults]). Add another wherever part
/// of the screen is laid out as a screen of its own.
///
/// {@category Theme}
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

/// Limits [child]'s content to [maxWidth], centred in the available space, so
/// on wide windows the content keeps a readable line length and the extra space
/// becomes margin.
///
/// It widens the grid's [KLayoutGrid.margin] instead of constraining [child],
/// so anything that reads the margin (a [KPageTitle], a [KTable]'s rows, a
/// board's padding) lines up with the column, while scroll views still span the
/// full width and scroll with the pointer anywhere across it. A window bar
/// stays outside it, spanning the full width.
///
/// {@category Theme}
class KMeasure extends StatelessWidget {
  const KMeasure({required this.child, this.maxWidth = defaultMaxWidth, super.key});

  final Widget child;

  /// The maximum content width between the margins.
  final double maxWidth;

  /// About seven 110px board cells with their gaps, or a table whose name
  /// column still reads together with the columns at its end.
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
