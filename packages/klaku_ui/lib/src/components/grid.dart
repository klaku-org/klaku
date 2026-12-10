import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Something a [KGrid] places: a widget that says how many columns and rows
/// of cells it spans. A tile is one; [KGridCell] makes anything else one.
abstract interface class KGridItem implements Widget {
  int get columnSpan;
  int get rowSpan;
}

/// [child] spanning [columns] by [rows] cells of a [KGrid].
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
@immutable
sealed class KGridRows {
  const KGridRows();

  /// As tall as a column is wide: cells are square, and the grid as tall as
  /// its items need. A start screen, which scrolls.
  static const square = _Square();

  /// Sharing the height the grid is given. A keypad under a display.
  static const fill = _Fill();

  /// Each [extent] tall.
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

class _Extent extends KGridRows {
  const _Extent(this.extent);

  final double extent;

  @override
  double _height({required double column, required double available, required int rows, required double gap}) => extent;
}

/// The grid: [children] set on columns of the [KLayoutGrid], packed as Metro
/// packed its tiles. Each goes in the first place it fits, reading across
/// and then down, so four small tiles fill the gap beside a medium one.
///
/// It is as many columns as the layout grid gives its width, unless
/// [columns] says otherwise (a keypad's four), with the layout grid's gutter
/// between them unless [gap] says otherwise ([KLayoutGrid.tight] for one
/// instrument). A child that is a [KGridItem] spans what it says; any other
/// takes one cell. Children keep the order they are given for the keyboard
/// and a screen reader.
class KGrid extends StatelessWidget {
  const KGrid({required this.children, this.columns, this.gap, this.rows = KGridRows.square, super.key});

  final List<Widget> children;

  /// How many columns; the layout grid's for this width when null.
  final int? columns;

  /// Between cells, across and down; the layout grid's gutter when null.
  final double? gap;

  final KGridRows rows;

  /// Where each of [spans] (columns, rows) goes, as the (column, row) of its
  /// top-left cell, on a grid [columns] wide.
  static List<(int, int)> place(List<(int, int)> spans, {required int columns}) {
    final taken = <(int, int)>{};
    final places = <(int, int)>[];
    for (final (across, down) in spans) {
      final width = math.min(across, columns);
      for (var row = 0;; row++) {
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

  static (int, int) _spanOf(Widget child) => child is KGridItem ? (child.columnSpan, child.rowSpan) : (1, 1);

  @override
  Widget build(BuildContext context) {
    final density = KlakuTheme.of(context).density;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The breakpoints are the window's: content set inside its margins.
        final layout = KLayoutGrid.forWidth(constraints.maxWidth + 2 * KLayoutGrid.marginFor(density), density);
        final columns = this.columns ?? layout.columns;
        final gap = this.gap ?? layout.gutter;
        final spans = [for (final child in children) _spanOf(child)];
        final places = place(spans, columns: columns);
        var rowCount = 0;
        for (final (i, (_, row)) in places.indexed) {
          rowCount = math.max(rowCount, row + spans[i].$2);
        }
        final column = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final rowHeight = rows._height(column: column, available: constraints.maxHeight, rows: rowCount, gap: gap);
        double across(int cells) => cells * column + (cells - 1) * gap;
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
}

/// The layout grid drawn over [child], to see what lines up: the margins
/// and columns as faint bands, and the baseline as hairlines. For the
/// catalog and for checking a screen; never left on in an app.
class KGridOverlay extends StatelessWidget {
  const KGridOverlay({required this.child, this.visible = true, super.key});

  final Widget child;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    final theme = KlakuTheme.of(context);
    return CustomPaint(
      foregroundPainter: _GridPainter(density: theme.density, column: theme.colors.accent, line: theme.colors.focus),
      child: child,
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.density, required this.column, required this.line});

  final KDensity density;
  final Color column;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = KLayoutGrid.forWidth(size.width, density);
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
  bool shouldRepaint(_GridPainter old) => old.density != density || old.column != column || old.line != line;
}
