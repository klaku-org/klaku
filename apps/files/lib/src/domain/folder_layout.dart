import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// Each tile's top-left cell, by name, on a board arranged at one width.
typedef TilePlaces = Map<String, (int, int)>;

/// How a folder's tiles are arranged, as it keeps it in its own hidden
/// `.layout.json`, so the arrangement goes where the folder goes: each
/// tile's size and colour where one was chosen, and, for each count of
/// columns it has been arranged on, where each tile was put.
///
/// Turning a phone sideways never rearranges the folder it has upright: a
/// width not yet arranged on is worked out from the nearest one that has
/// been ([KTileLayout.fitted]), and kept only once arranged on. A thing new
/// in the folder goes at the foot; a thing gone is forgotten when the
/// layout is next kept.
@immutable
class FolderLayout {
  const FolderLayout({this.sizes = const {}, this.swatches = const {}, this.places = const {}});

  final Map<String, KTileSize> sizes;
  final Map<String, KSwatchName> swatches;
  final Map<int, TilePlaces> places;

  /// Where the tiles of [shown] are, each by name and the size it starts
  /// at, on a board [columns] wide; in [shown]'s order where it has not
  /// been arranged.
  KTileLayout layoutFor(int columns, List<(String, KTileSize)> shown) {
    final sized = [for (final (name, size) in shown) (name, sizes[name] ?? size)];
    final kept = places[columns];
    if (kept != null) {
      var layout = KTileLayout(columns, {
        for (final (name, size) in sized)
          if (kept[name] case (final column, final row)) name: KTilePlace(size, column, row),
      });
      // A thing with no place here, new in the folder, goes at the foot.
      for (final (name, size) in sized) {
        layout = layout.added(name, size);
      }
      // Rows only a thing now gone was in are not left as a blank band.
      return layout.settled().collapsed();
    }
    final nearest = _nearest(columns);
    if (nearest != null) return layoutFor(nearest, shown).fitted(columns);
    return KTileLayout.packed(columns, sized);
  }

  /// [layout] kept at its width; what is not in it keeps its places there.
  FolderLayout arranged(KTileLayout layout) => FolderLayout(
    sizes: {...sizes, for (final MapEntry(key: name, value: p) in layout.places.entries) name: p.size},
    swatches: swatches,
    places: _with(layout, places),
  );

  /// [name] made [size], at every width arranged on, the rest making way.
  FolderLayout resized(String name, KTileSize size, List<(String, KTileSize)> shown) {
    var all = places;
    for (final columns in places.keys) {
      all = _with(layoutFor(columns, shown).resized(name, size), all);
    }
    return FolderLayout(sizes: {...sizes, name: size}, swatches: swatches, places: all);
  }

  /// [name] coloured [swatch]; its own colour again, its kind's or its
  /// icon's, where null.
  FolderLayout recoloured(String name, KSwatchName? swatch) => FolderLayout(
    sizes: sizes,
    swatches: swatch == null ? ({...swatches}..remove(name)) : {...swatches, name: swatch},
    places: places,
  );

  /// [from]'s size, colour and places given to [to]: a rename keeps its
  /// tile where it was.
  FolderLayout renamed(String from, String to) {
    Map<String, V> moved<V>(Map<String, V> map) => {for (final e in map.entries) e.key == from ? to : e.key: e.value};
    return FolderLayout(
      sizes: moved(sizes),
      swatches: moved(swatches),
      places: {for (final MapEntry(key: columns, value: kept) in places.entries) columns: moved(kept)},
    );
  }

  /// Only what is in [names]: what has gone from the folder forgotten.
  FolderLayout keeping(Set<String> names) => FolderLayout(
    sizes: {
      for (final e in sizes.entries)
        if (names.contains(e.key)) e.key: e.value,
    },
    swatches: {
      for (final e in swatches.entries)
        if (names.contains(e.key)) e.key: e.value,
    },
    places: {
      for (final MapEntry(key: columns, value: kept) in places.entries)
        columns: {
          for (final e in kept.entries)
            if (names.contains(e.key)) e.key: e.value,
        },
    },
  );

  static Map<int, TilePlaces> _with(KTileLayout layout, Map<int, TilePlaces> all) {
    final away = {
      for (final MapEntry(key: name, value: at) in (all[layout.columns] ?? const <String, (int, int)>{}).entries)
        if (!layout.places.containsKey(name)) name: at,
    };
    return {
      ...all,
      layout.columns: {
        ...away,
        for (final MapEntry(key: name, value: p) in layout.places.entries) name: (p.column, p.row),
      },
    };
  }

  /// The count of columns arranged on nearest [columns], the narrower of two
  /// as near; none when it has not been arranged.
  int? _nearest(int columns) {
    int? nearest;
    for (final c in places.keys) {
      final d = (c - columns).abs();
      if (nearest == null || d < (nearest - columns).abs() || (d == (nearest - columns).abs() && c < nearest)) {
        nearest = c;
      }
    }
    return nearest;
  }

  Map<String, Object> toJson() => {
    'sizes': {for (final e in sizes.entries) e.key: e.value.name},
    'swatches': {for (final e in swatches.entries) e.key: e.value.name},
    'places': {
      for (final MapEntry(key: columns, value: kept) in places.entries)
        '$columns': {
          for (final MapEntry(key: name, value: (column, row)) in kept.entries) name: [column, row],
        },
    },
  };

  /// A layout as [toJson] wrote it; what cannot be read, a size or colour
  /// this version does not know, a width, a place, is left out.
  static FolderLayout fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const FolderLayout();
    T? named<T extends Enum>(List<T> values, Object? name) => values.where((v) => v.name == name).firstOrNull;
    return FolderLayout(
      sizes: {
        if (json['sizes'] case final Map<String, Object?> sizes)
          for (final e in sizes.entries) e.key: ?named(KTileSize.values, e.value),
      },
      swatches: {
        if (json['swatches'] case final Map<String, Object?> swatches)
          for (final e in swatches.entries) e.key: ?named(KSwatchName.values, e.value),
      },
      places: {
        if (json['places'] case final Map<String, Object?> widths)
          for (final MapEntry(key: columns, value: kept) in widths.entries)
            if ((int.tryParse(columns), kept) case (final int count, final Map<String, Object?> kept) when count > 0)
              count: {
                for (final MapEntry(key: name, value: at) in kept.entries)
                  if (at case [final int column, final int row]) name: (column, row),
              },
      },
    );
  }
}
