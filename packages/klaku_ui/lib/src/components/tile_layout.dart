import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'grid.dart';
import 'tile.dart';

/// Where a tile is on a [KTileLayout]: its size, and the column and row of
/// its top-left cell.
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

/// Tiles set where someone put them, on a grid [columns] wide: a start
/// screen, as Metro's was, with holes left where they were left.
///
/// Each tile has a place of its own; a cell no tile covers is a hole, and
/// nothing moves up or across to fill one. What moves is what is in the
/// way: a tile set down on others pushes them down, and they push what they
/// land on. The one tidying is of rows: a row left with nothing in it closes
/// up, so a start never has a blank band across it.
///
/// Every change gives a new layout; a layout is never changed in place.
@immutable
class KTileLayout {
  KTileLayout(this.columns, Map<String, KTilePlace> places) : places = Map.unmodifiable(places);

  /// [tiles] in order, each in the first place it fits, as [KGrid] packs
  /// them: a start that has not been arranged yet.
  factory KTileLayout.packed(int columns, List<(String, KTileSize)> tiles) {
    final at = KGrid.place([for (final (_, size) in tiles) (size.columns, size.rows)], columns: columns);
    return KTileLayout(columns, {
      for (final (i, (id, size)) in tiles.indexed) id: KTilePlace(size, at[i].$1, at[i].$2),
    });
  }

  final int columns;
  final Map<String, KTilePlace> places;

  /// How many rows the tiles reach down to.
  int get rows => places.values.fold(0, (rows, p) => math.max(rows, p.row + p.size.rows));

  /// The tiles as they are read: along each row, then down, by their
  /// top-left cells. The order for the keyboard and a screen reader.
  List<String> get readingOrder => [...places.keys]..sort((a, b) => _byReading(places[a]!, places[b]!));

  /// How many columns a tile of [size] takes here: no more than there are.
  int widthOf(KTileSize size) => math.min(size.columns, columns);

  /// [id] taken up and set down at [column] and [row], pushing what it lands
  /// on down; then, where [collapse], rows left empty closing up. A place
  /// past the edge is brought back in.
  KTileLayout moved(String id, int column, int row, {bool collapse = true}) {
    final place = places[id];
    if (place == null) return this;
    return _without(id).placed(id, place.size, column, row, collapse: collapse);
  }

  /// [id], of [size], set down at [column] and [row] as [moved] sets a tile
  /// down: a tile that comes back to where it was, pushing down what moved
  /// in while it was away. Rows are left as they are unless [collapse].
  KTileLayout placed(String id, KTileSize size, int column, int row, {bool collapse = false}) {
    final width = widthOf(size);
    final at = KTilePlace(size, column.clamp(0, columns - width), math.max(0, row));
    final pushed = _settle({..._without(id).places, id: at}, first: id);
    return collapse ? pushed.collapsed() : pushed;
  }

  /// [id], of [size], in a row of its own below the rest: a new pin, which
  /// never fills a hole left on purpose.
  KTileLayout added(String id, KTileSize size) {
    if (places.containsKey(id)) return this;
    return KTileLayout(columns, {...places, id: KTilePlace(size, 0, rows)});
  }

  /// Without [id], what it leaves a hole, and rows it empties closed up.
  KTileLayout removed(String id) => places.containsKey(id) ? _without(id).collapsed() : this;

  /// [id] made [size] where it is, brought in from the edge if it no longer
  /// fits there: grown, it pushes down what it covers; shrunk, it leaves
  /// the cells it gave up empty.
  KTileLayout resized(String id, KTileSize size) {
    final place = places[id];
    if (place == null || place.size == size) return this;
    return placed(id, size, place.column, place.row, collapse: true);
  }

  /// Rows that nothing is in, closed up.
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

  /// The same tiles for a grid [columns] wide: in this one's reading order,
  /// each in the first place it fits, its holes not carried over, which on
  /// another width would fall in other places.
  KTileLayout fitted(int columns) =>
      KTileLayout.packed(columns, [for (final id in readingOrder) (id, places[id]!.size)]);

  /// Tiles that overlap or run past the edge set right: each, along the rows
  /// and down, brought in from the edge and pushed down until it is clear
  /// of those before it. For places read from a file, which may be wrong.
  KTileLayout settled() => _settle(places);

  KTileLayout _without(String id) => KTileLayout(columns, {...places}..remove(id));

  /// [first] kept where it is, then the rest in reading order, each pushed
  /// down until it covers nothing already set.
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
