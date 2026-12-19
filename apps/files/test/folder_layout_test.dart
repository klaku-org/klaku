import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/domain/folder_layout.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  const shown = [('a', KTileSize.medium), ('b', KTileSize.small), ('c', KTileSize.small)];

  test('not yet arranged, tiles go in order', () {
    final layout = const FolderLayout().layoutFor(4, shown);
    expect(layout.readingOrder, ['a', 'b', 'c']);
  });

  test('arranged, a width keeps its places, and a new thing goes at the foot', () {
    final arranged = const FolderLayout().arranged(
      KTileLayout(4, {
        'c': const KTilePlace(KTileSize.small, 0, 0),
        'a': const KTilePlace(KTileSize.medium, 2, 0),
        'b': const KTilePlace(KTileSize.small, 0, 1),
      }),
    );
    final layout = arranged.layoutFor(4, [...shown, ('d', KTileSize.small)]);
    expect(layout.places['c'], const KTilePlace(KTileSize.small, 0, 0));
    expect(layout.places['a'], const KTilePlace(KTileSize.medium, 2, 0));
    expect(layout.places['d']!.row, 2);
  });

  test('a width not arranged on is fitted from the nearest that was', () {
    final arranged = const FolderLayout().arranged(
      KTileLayout(4, {
        'c': const KTilePlace(KTileSize.small, 0, 0),
        'a': const KTilePlace(KTileSize.medium, 1, 0),
        'b': const KTilePlace(KTileSize.small, 3, 0),
      }),
    );
    expect(arranged.layoutFor(6, shown).readingOrder, ['c', 'a', 'b']);
    expect(arranged.places.keys, [4]);
  });

  test('a size, a colour and places go with a rename, and what is gone is forgotten', () {
    final layout = const FolderLayout()
        .arranged(KTileLayout(4, {'a': const KTilePlace(KTileSize.wide, 0, 0)}))
        .recoloured('a', KSwatchName.rose)
        .renamed('a', 'z')
        .keeping({'z'});
    expect(layout.sizes, {'z': KTileSize.wide});
    expect(layout.swatches, {'z': KSwatchName.rose});
    expect(layout.places[4], {'z': (0, 0)});
    expect(layout.keeping({}).places[4], isEmpty);
  });

  test('a colour chosen can be forgotten, for the tile\'s own again', () {
    final layout = const FolderLayout().recoloured('a', KSwatchName.rose).recoloured('b', KSwatchName.sky);
    expect(layout.recoloured('a', null).swatches, {'b': KSwatchName.sky});
  });

  test('what this version cannot read is left out', () {
    final layout = FolderLayout.fromJson({
      'sizes': {'a': 'huge', 'b': 'small'},
      'swatches': {'a': 'teal'},
      'places': {
        '4': {
          'a': [0, 0],
          'b': 'here',
        },
        'many': <String, Object?>{},
      },
    });
    expect(layout.sizes, {'b': KTileSize.small});
    expect(layout.swatches, isEmpty);
    expect(layout.places, {
      4: {'a': (0, 0)},
    });
    expect(FolderLayout.fromJson('nonsense').places, isEmpty);
  });
}
