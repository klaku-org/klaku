import 'package:flutter/widgets.dart';

import '../theme/theme.dart';
import 'metrics.dart';

/// The layout grid every screen is set on: [columns] across, [gutter]
/// between them, [margin] from the window's edge to the first; and under
/// everything a [baseline] of 4px that line heights, row heights and space
/// all fall on, so words in neighbouring columns share their lines, as in
/// Metro.
///
/// The columns follow the width: 4 on a phone or a narrow window, 8 on a
/// tablet or a half screen, 12 wider. The margin follows the density.
/// Tiles are set on the same grid: their gap is the gutter, so a start
/// screen's tiles stand on the page's columns.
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

  /// The grid for a window [width] wide, at [density].
  factory KLayoutGrid.forWidth(double width, KDensity density) => KLayoutGrid(
        columns: width < medium ? 4 : (width < expanded ? 8 : 12),
        gutter: width < medium ? KSpace.s8 : KSpace.s16,
        margin: marginFor(density),
      );

  /// The margin at [density]: wider under a mouse, where a window has room.
  static double marginFor(KDensity density) => density == KDensity.compact ? KSpace.s20 : KSpace.s16;

  /// The narrowest a screen is laid out for, 240px: narrower, it keeps this
  /// width and scrolls, rather than squeeze its words.
  static const narrowest = 240.0;

  /// A menu's least width at [density], so short items still make a
  /// column to read down; and its most, [menuMaxWidth], so a long one wraps
  /// to a measure.
  static double menuMinWidth(KDensity density) => density == KDensity.compact ? 200 : 240;
  static const menuMaxWidth = 320.0;

  /// The grid for content [width] wide, set inside the margins: the
  /// breakpoints are the window's, margins and all.
  factory KLayoutGrid.forContent(double width, KDensity density) => KLayoutGrid.forWidth(width + 2 * marginFor(density), density);

  /// The grid for the window [context] is in.
  static KLayoutGrid of(BuildContext context) =>
      KLayoutGrid.forWidth(MediaQuery.sizeOf(context).width, KlakuTheme.of(context).density);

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
