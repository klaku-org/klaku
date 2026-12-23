import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../theme/theme.dart';

/// An item a [KGrid] places: a widget that declares how many columns and rows
/// of cells it spans. Tiles implement it; [KGridCell] wraps any other widget.
///
/// {@category Layout}
abstract interface class KGridItem implements Widget {
  int get columnSpan;
  int get rowSpan;
}

/// Places [child] across [columns] × [rows] cells of a [KGrid].
///
/// {@category Layout}
class KGridCell extends StatelessWidget implements KGridItem {
  const KGridCell({required this.child, this.columns = 1, this.rows = 1, super.key});

  final Widget child;
  final int columns;
  final int rows;

  @override
  int get columnSpan => columns;

  @override
  int get rowSpan => rows;

  @override
  Widget build(BuildContext context) => child;
}

/// How tall a [KGrid]'s rows are.
///
/// {@category Layout}
@immutable
sealed class KGridRows {
  const KGridRows();

  /// Rows as tall as a column is wide, so cells are square and the grid is as
  /// tall as its items need. For a scrolling home screen.
  static const square = _Square();

  /// Rows sharing the grid's available height equally. For a keypad below a
  /// display.
  static const fill = _Fill();

  /// Each row as tall as its tallest item: for self-sizing sections laid out
  /// side by side on the columns. Each item spans one row.
  static const content = _Content();

  /// Rows of fixed height [extent].
  const factory KGridRows.extent(double extent) = _Extent;

  double _height({required double column, required double available, required int rows, required double gap});
}

class _Square extends KGridRows {
  const _Square();

  @override
  double _height({required double column, required double available, required int rows, required double gap}) => column;
}

class _Fill extends KGridRows {
  const _Fill();

  @override
  double _height({required double column, required double available, required int rows, required double gap}) {
    assert(available.isFinite, 'A KGrid whose rows fill must be given a height.');
    return rows == 0 ? 0 : (available - gap * (rows - 1)) / rows;
  }
}

class _Content extends KGridRows {
  const _Content();

  @override
  double _height({required double column, required double available, required int rows, required double gap}) =>
      throw StateError('Rows that size to their content have no one height.');
}

class _Extent extends KGridRows {
  const _Extent(this.extent);

  final double extent;

  @override
  double _height({required double column, required double available, required int rows, required double gap}) => extent;
}

/// A grid that places [children] on the [KLayoutGrid]'s columns, packed
/// densely: each item goes in the first position it fits, reading across then
/// down, so four small tiles fill the gap next to a medium one.
///
/// The column count is the layout grid's for the available width unless
/// [columns] overrides it (e.g. a keypad's four), with the layout grid's gutter
/// between cells unless [gap] overrides it (e.g. [KLayoutGrid.tight] for one
/// control). A [KGridItem] child spans what it declares; any other child takes
/// one cell. Children keep their given order for keyboard navigation and screen
/// readers.
///
/// {@category Layout}
class KGrid extends StatelessWidget {
  const KGrid({
    required this.children,
    this.columns,
    this.gap,
    this.rows = KGridRows.square,
    this.itemWidth,
    super.key,
  });

  final List<Widget> children;

  /// The column count. Defaults to the layout grid's for the width.
  final int? columns;

  /// The gap between cells in both directions. Defaults to the layout grid's
  /// gutter.
  final double? gap;

  final KGridRows rows;

  /// The minimum width of a child that doesn't declare a span: it spans as many
  /// columns as needed to reach this width, so a list of swatches or icons has
  /// few per row on a phone and more in a wide window.
  final double? itemWidth;

  /// The position of each of [spans] (columns, rows) as the (column, row) of
  /// its top-left cell, on a grid [columns] wide.
  static List<(int, int)> place(List<(int, int)> spans, {required int columns}) {
    final taken = <(int, int)>{};
    final places = <(int, int)>[];
    for (final (across, down) in spans) {
      final width = math.min(across, columns);
      for (var row = 0; ; row++) {
        final column = _firstFree(taken, row, width, down, columns);
        if (column == null) continue;
        for (var y = row; y < row + down; y++) {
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

  (int, int) _spanOf(Widget child, {required double column, required double gap, required int columns}) {
    if (child is KGridItem) return (child.columnSpan, child.rowSpan);
    final width = itemWidth;
    if (width == null) return (1, 1);
    return (((width + gap) / (column + gap)).ceil().clamp(1, columns), 1);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = KLayoutGrid.forContent(constraints.maxWidth);
        final columns = this.columns ?? layout.columns;
        final gap = this.gap ?? layout.gutter;
        final column = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final spans = [for (final child in children) _spanOf(child, column: column, gap: gap, columns: columns)];
        final places = place(spans, columns: columns);
        var rowCount = 0;
        for (final (i, (_, row)) in places.indexed) {
          rowCount = math.max(rowCount, row + spans[i].$2);
        }
        double across(int cells) => cells * column + (cells - 1) * gap;
        if (rows is _Content) {
          return _byContent(places, spans, columns: columns, gap: gap, rowCount: rowCount, across: across);
        }
        final rowHeight = rows._height(column: column, available: constraints.maxHeight, rows: rowCount, gap: gap);
        double down(int cells) => cells * rowHeight + (cells - 1) * gap;
        return SizedBox(
          width: constraints.maxWidth,
          height: rowCount == 0 ? 0 : down(rowCount),
          child: Stack(
            children: [
              for (final (i, (x, y)) in places.indexed)
                PositionedDirectional(
                  start: x * (column + gap),
                  top: y * (rowHeight + gap),
                  width: across(math.min(spans[i].$1, columns)),
                  height: down(spans[i].$2),
                  child: children[i],
                ),
            ],
          ),
        );
      },
    );
  }

  /// Lays out rows by content: each row as tall as its tallest item, the others
  /// stretched to match, with rows [gap] apart.
  Widget _byContent(
    List<(int, int)> places,
    List<(int, int)> spans, {
    required int columns,
    required double gap,
    required int rowCount,
    required double Function(int cells) across,
  }) {
    assert(spans.every((s) => s.$2 == 1), 'In rows that size to their content, each item spans one row.');
    final rows = <Widget>[];
    for (var y = 0; y < rowCount; y++) {
      final inRow = [
        for (final (i, (x, row)) in places.indexed)
          if (row == y) (x, i),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      final cells = <Widget>[];
      var at = 0;
      for (final (x, i) in inRow) {
        // An empty cell before it keeps its place, as the gaps do.
        if (x > at) cells.add(SizedBox(width: across(x - at) + gap));
        final width = math.min(spans[i].$1, columns);
        cells.add(SizedBox(width: across(width), child: children[i]));
        at = x + width;
        if (at < columns) cells.add(SizedBox(width: gap));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: rows,
    );
  }
}

/// Draws the layout grid over [child] to check alignment: margins and columns
/// as faint bands, and baselines as hairlines. For the catalog and debugging
/// only; never left on in an app.
///
/// {@category Layout}
class KGridOverlay extends StatelessWidget {
  const KGridOverlay({required this.child, this.visible = true, super.key});

  final Widget child;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    final theme = KlakuTheme.of(context);
    return CustomPaint(
      foregroundPainter: _GridPainter(column: theme.colors.accent, line: theme.colors.focus),
      child: child,
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.column, required this.line});

  final Color column;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = KLayoutGrid.forWidth(size.width);
    final inner = size.width - grid.margin * 2;
    final band = Paint()..color = column.withValues(alpha: 0.08);
    final width = grid.columnWidth(inner);
    for (var i = 0; i < grid.columns; i++) {
      canvas.drawRect(Rect.fromLTWH(grid.margin + i * (width + grid.gutter), 0, width, size.height), band);
    }
    final rule = Paint()
      ..color = line.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var y = KLayoutGrid.baseline; y < size.height; y += KLayoutGrid.baseline) {
      canvas.drawLine(Offset(0, y - 0.5), Offset(size.width, y - 0.5), rule);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.column != column || old.line != line;
}

/// Sizes [child] to the width of [columns] layout grid columns plus the gutters
/// between them, at the start of the available space. E.g. a form's fields four
/// columns wide, or a phone-width specimen on a wide page. Where the grid has
/// fewer columns, as on a phone, it uses all of them.
///
/// {@category Layout}
class KSpan extends StatelessWidget {
  const KSpan({required this.columns, required this.child, super.key});

  final int columns;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = KLayoutGrid.forContent(constraints.maxWidth);
        return Align(
          alignment: AlignmentDirectional.topStart,
          widthFactor: 1,
          child: SizedBox(width: grid.span(math.min(columns, grid.columns), constraints.maxWidth), child: child),
        );
      },
    );
  }
}
