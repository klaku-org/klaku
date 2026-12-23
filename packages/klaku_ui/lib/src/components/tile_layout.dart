import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'grid.dart';
import 'tile.dart';

/// A tile's position in a [KTileLayout]: its size, and the column and row of
/// its top-left cell.
///
/// {@category Tiles}
@immutable
class KTilePlace {
  const KTilePlace(this.size, this.column, this.row);

  final KTileSize size;
  final int column;
  final int row;

  KTilePlace copyWith({KTileSize? size, int? column, int? row}) =>
      KTilePlace(size ?? this.size, column ?? this.column, row ?? this.row);

  @override
  bool operator ==(Object other) =>
      other is KTilePlace && other.size == size && other.column == column && other.row == row;

  @override
  int get hashCode => Object.hash(size, column, row);

  @override
  String toString() => 'KTilePlace(${size.name}, $column, $row)';
}

/// Tiles positioned where the user placed them, on a grid [columns] wide: a
/// home screen, including gaps the user left.
///
/// Each tile has a fixed position; uncovered cells are gaps, and nothing moves
/// up or across to fill them. Only tiles in the way move: a tile dropped on
/// others pushes them down, and they push whatever they land on. The only
/// automatic tidying is of rows: an empty row is removed, so there's never a
/// blank band across the screen.
///
/// Immutable: every change returns a new layout.
///
/// {@category Tiles}
@immutable
class KTileLayout {
  KTileLayout(this.columns, Map<String, KTilePlace> places) : places = Map.unmodifiable(places);

  /// Places [tiles] in order, each in the first position it fits, as [KGrid]
  /// packs them: the layout of a home screen that hasn't been arranged yet.
  factory KTileLayout.packed(int columns, List<(String, KTileSize)> tiles) {
    final at = KGrid.place([for (final (_, size) in tiles) (size.columns, size.rows)], columns: columns);
    return KTileLayout(columns, {
      for (final (i, (id, size)) in tiles.indexed) id: KTilePlace(size, at[i].$1, at[i].$2),
    });
  }

  final int columns;
  final Map<String, KTilePlace> places;

  /// The number of rows the tiles occupy.
  int get rows => places.values.fold(0, (rows, p) => math.max(rows, p.row + p.size.rows));

  /// The tile ids in reading order (along each row, then down, by top-left
  /// cell): the order for keyboard navigation and screen readers.
  List<String> get readingOrder => [...places.keys]..sort((a, b) => _byReading(places[a]!, places[b]!));

  /// The number of columns a tile of [size] takes here, capped at the grid's
  /// width.
  int widthOf(KTileSize size) => math.min(size.columns, columns);

  /// Moves [id] to [column] and [row], pushing down whatever it lands on, then,
  /// if [collapse], removes empty rows. A position past the edge is clamped in.
  KTileLayout moved(String id, int column, int row, {bool collapse = true}) {
    final place = places[id];
    if (place == null) return this;
    return _without(id).placed(id, place.size, column, row, collapse: collapse);
  }

  /// Places [id] of [size] at [column] and [row] the way [moved] does: for a
  /// tile returning to its spot, pushing down whatever moved in while it was
  /// away. Empty rows are kept unless [collapse].
  KTileLayout placed(String id, KTileSize size, int column, int row, {bool collapse = false}) {
    final width = widthOf(size);
    final at = KTilePlace(size, column.clamp(0, columns - width), math.max(0, row));
    final pushed = _settle({..._without(id).places, id: at}, first: id);
    return collapse ? pushed.collapsed() : pushed;
  }

  /// Adds [id] of [size] in a new row below everything else: for a newly pinned
  /// tile, which never fills a gap the user left on purpose.
  KTileLayout added(String id, KTileSize size) {
    if (places.containsKey(id)) return this;
    return KTileLayout(columns, {...places, id: KTilePlace(size, 0, rows)});
  }

  /// Removes [id], leaving a gap where it was, and removes any rows it leaves
  /// empty.
  KTileLayout removed(String id) => places.containsKey(id) ? _without(id).collapsed() : this;

  /// Resizes [id] to [size] in place, clamped in from the edge if it no longer
  /// fits. Growing pushes down what it now covers; shrinking leaves the freed
  /// cells empty.
  KTileLayout resized(String id, KTileSize size) {
    final place = places[id];
    if (place == null || place.size == size) return this;
    return placed(id, size, place.column, place.row, collapse: true);
  }

  /// Removes empty rows.
  KTileLayout collapsed() {
    final used = List.filled(rows, false);
    for (final p in places.values) {
      for (var y = p.row; y < p.row + p.size.rows; y++) {
        used[y] = true;
      }
    }
    final emptyAbove = <int>[];
    var empty = 0;
    for (final u in used) {
      emptyAbove.add(empty);
      if (!u) empty++;
    }
    if (empty == 0) return this;
    return KTileLayout(columns, {
      for (final MapEntry(:key, :value) in places.entries) key: value.copyWith(row: value.row - emptyAbove[value.row]),
    });
  }

  /// The same tiles for a grid [columns] wide: in this layout's reading order,
  /// each in the first position it fits. Gaps aren't carried over, since they'd
  /// fall in different places at another width.
  KTileLayout fitted(int columns) =>
      KTileLayout.packed(columns, [for (final id in readingOrder) (id, places[id]!.size)]);

  /// Fixes tiles that overlap or extend past the edge: each one, in reading
  /// order, is clamped in from the edge and pushed down until it clears those
  /// before it. For positions read from a file, which may be invalid.
  KTileLayout settled() => _settle(places);

  KTileLayout _without(String id) => KTileLayout(columns, {...places}..remove(id));

  /// Keeps [first] in place, then places the rest in reading order, each pushed
  /// down until it covers nothing already placed.
  KTileLayout _settle(Map<String, KTilePlace> places, {String? first}) {
    final taken = <(int, int)>{};
    final settled = <String, KTilePlace>{};
    void set(String id, KTilePlace p) {
      settled[id] = p;
      taken.addAll(_cells(p));
    }

    if (first != null) set(first, places[first]!);
    final rest = [
      for (final id in places.keys)
        if (id != first) id,
    ]..sort((a, b) => _byReading(places[a]!, places[b]!));
    for (final id in rest) {
      final given = places[id]!;
      var p = given.copyWith(column: given.column.clamp(0, columns - widthOf(given.size)), row: math.max(0, given.row));
      while (_cells(p).any(taken.contains)) {
        p = p.copyWith(row: p.row + 1);
      }
      set(id, p);
    }
    return KTileLayout(columns, settled);
  }

  Iterable<(int, int)> _cells(KTilePlace p) sync* {
    for (var y = p.row; y < p.row + p.size.rows; y++) {
      for (var x = p.column; x < p.column + widthOf(p.size); x++) {
        yield (x, y);
      }
    }
  }

  static int _byReading(KTilePlace a, KTilePlace b) =>
      a.row != b.row ? a.row.compareTo(b.row) : a.column.compareTo(b.column);

  @override
  bool operator ==(Object other) => other is KTileLayout && other.columns == columns && mapEquals(other.places, places);

  @override
  int get hashCode =>
      Object.hash(columns, Object.hashAllUnordered(places.entries.map((e) => Object.hash(e.key, e.value))));

  @override
  String toString() => 'KTileLayout($columns columns, $places)';
}
