import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Builds a layout from rows of cells, one letter per tile and a dot for a gap;
/// the cells a letter covers give its position and size.
KTileLayout layout(List<String> rows) {
  final cells = <String, List<(int, int)>>{};
  for (final (y, row) in rows.indexed) {
    for (final (x, c) in row.split('').indexed) {
      if (c != '.') (cells[c] ??= []).add((x, y));
    }
  }
  return KTileLayout(rows.first.length, {
    for (final MapEntry(:key, :value) in cells.entries)
      key: () {
        final left = value.map((c) => c.$1).reduce((a, b) => a < b ? a : b);
        final top = value.map((c) => c.$2).reduce((a, b) => a < b ? a : b);
        final width = value.map((c) => c.$1).reduce((a, b) => a > b ? a : b) - left + 1;
        final height = value.map((c) => c.$2).reduce((a, b) => a > b ? a : b) - top + 1;
        final size = KTileSize.values.firstWhere((s) => s.columns == width && s.rows == height);
        return KTilePlace(size, left, top);
      }(),
  });
}

/// Draws [l] in the notation [layout] parses.
List<String> draw(KTileLayout l) {
  final grid = List.generate(l.rows, (_) => List.filled(l.columns, '.'));
  for (final MapEntry(:key, :value) in l.places.entries) {
    for (var y = value.row; y < value.row + value.size.rows; y++) {
      for (var x = value.column; x < value.column + l.widthOf(value.size); x++) {
        grid[y][x] = key;
      }
    }
  }
  return [for (final row in grid) row.join()];
}

void main() {
  test('a start not yet arranged is packed as KGrid packs it', () {
    final l = KTileLayout.packed(4, [
      ('A', KTileSize.medium),
      ('b', KTileSize.small),
      ('c', KTileSize.small),
      ('d', KTileSize.small),
      ('W', KTileSize.wide),
    ]);
    expect(draw(l), ['AAbc', 'AAd.', 'WWWW', 'WWWW']);
    expect(l.readingOrder, ['A', 'b', 'c', 'd', 'W']);
  });

  test('a tile moved to a hole goes there, and leaves one where it was', () {
    final l = layout(['AAb.', 'AA..']);
    expect(draw(l.moved('b', 3, 1)), ['AA..', 'AA.b']);
  });

  test('a tile set down on others pushes them down, and they push what they land on', () {
    expect(draw(layout(['ab..', 'c...', 'd...']).moved('b', 0, 0)), ['b...', 'a...', 'c...', 'd...']);
    expect(draw(layout(['ab', 'c.']).moved('c', 0, 0)), ['cb', 'a.']);
    // A medium tile set on two small ones: they go below it.
    final m = layout(['AA..', 'AA..', 'bc..']);
    expect(draw(m.moved('A', 0, 1)), ['AA..', 'AA..', 'bc..']);
    expect(draw(m.moved('A', 2, 1)), ['..AA', 'bcAA']);
  });

  test('pushing is from the layout as it was, so passing over a tile leaves it be', () {
    final start = layout(['ab..', 'c...']);
    expect(draw(start.moved('a', 1, 0, collapse: false)), ['.a..', 'cb..']);
    // Taken on past b, from where it started: b is back in its place.
    expect(draw(start.moved('a', 3, 0, collapse: false)), ['.b.a', 'c...']);
  });

  test('holes are left where they are: nothing moves up or across to fill one', () {
    expect(draw(layout(['a..b', '....', 'c...']).moved('b', 3, 2)), ['a...', 'c..b']);
    expect(draw(layout(['a.b.', '.c..']).moved('c', 3, 0)), ['a.bc']);
    expect(draw(layout(['a.b.', 'cd..']).moved('d', 3, 0)), ['a.bd', 'c...']);
  });

  test('rows left empty close up, once the tile is set down', () {
    final l = layout(['a...', 'b...', 'c...']);
    expect(draw(l.moved('b', 1, 0)), ['ab..', 'c...']);
    // While it is held, its row stays, so what is under the finger keeps still.
    expect(draw(l.moved('b', 1, 0, collapse: false)), ['ab..', '....', 'c...']);
    // A row a tall tile reaches into is not empty.
    expect(draw(layout(['AAb.', 'AA..', 'c...']).moved('b', 3, 2)), ['AA..', 'AA..', 'c..b']);
  });

  test('a place past the edge is brought in; a tile wider than the grid takes all of it', () {
    final l = layout(['AAb.', 'AA..']);
    expect(draw(l.moved('A', 3, 0)), ['..AA', '..AA', '..b.']);
    expect(draw(l.moved('b', -2, -1)), ['b...', 'AA..', 'AA..']);
    expect(draw(KTileLayout(2, {'W': const KTilePlace(KTileSize.wide, 1, 0)}).settled()), ['WW', 'WW']);
  });

  test('a new pin goes in a row of its own below the rest, never into a hole', () {
    final l = layout(['a..b', '....', 'c...']);
    expect(draw(l.added('n', KTileSize.small)), ['a..b', '....', 'c...', 'n...']);
    expect(l.added('a', KTileSize.medium), l);
  });

  test('unpinning leaves a hole, and closes a row it empties', () {
    final l = layout(['ab..', 'c...', 'd...']);
    expect(draw(l.removed('b')), ['a...', 'c...', 'd...']);
    expect(draw(l.removed('c')), ['ab..', 'd...']);
  });

  test('growing pushes down what it covers; shrinking leaves the cells it gave up', () {
    expect(draw(layout(['ab..', 'cd..']).resized('a', KTileSize.medium)), ['aa..', 'aa..', 'cb..', '.d..']);
    expect(draw(layout(['AA..', 'AAb.']).resized('A', KTileSize.small)), ['A...', '..b.']);
    // Grown past the edge, it comes in from it.
    expect(layout(['..ab']).resized('b', KTileSize.medium).places['b'], const KTilePlace(KTileSize.medium, 2, 0));
  });

  test('another width takes the tiles in reading order, packed, the holes not carried', () {
    final l = layout(['a..b', '....', 'CC..', 'CC..']);
    expect(draw(l.fitted(2)), ['ab', 'CC', 'CC']);
    expect(draw(l.fitted(8)), ['abCC....', '..CC....']);
  });

  test('places read wrong are set right: overlaps pushed down in reading order, edges brought in', () {
    final l = KTileLayout(4, {
      'a': const KTilePlace(KTileSize.medium, 0, 0),
      'b': const KTilePlace(KTileSize.small, 1, 1),
      'c': const KTilePlace(KTileSize.small, 9, 0),
    });
    expect(draw(l.settled()), ['aa.c', 'aa..', '.b..']);
  });

  test('a tile that comes back to its place pushes down what moved in while it was away', () {
    expect(draw(layout(['ab..', 'c...']).placed('r', KTileSize.small, 1, 0)), ['ar..', 'cb..']);
  });
}
