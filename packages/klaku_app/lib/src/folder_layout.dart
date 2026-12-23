import 'dart:convert';

import 'package:file/file.dart';
import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'json_file.dart';

/// Each tile's top-left cell, by name, on a board arranged at one width.
///
/// {@category Platform}
typedef TilePlaces = Map<String, (int, int)>;

/// How a folder's tiles are arranged, stored in the folder's own hidden
/// `.layout.json` ([FolderLayoutFile]) so the arrangement moves with the
/// folder: each tile's chosen size and color, and for each column count the
/// folder has been arranged at, where each tile was placed.
///
/// It is shared by every app that shows the folder's files: a note's color is
/// the color of its tile in Files, whichever app chose it.
///
/// Rotating a phone never rearranges the portrait layout: a width that hasn't
/// been arranged yet is derived from the nearest one that has
/// ([KTileLayout.fitted]), and only saved once the user arranges it. New items
/// go at the bottom; removed items are forgotten the next time the layout is
/// saved.
///
/// {@category Platform}
@immutable
class FolderLayout {
  const FolderLayout({this.sizes = const {}, this.swatches = const {}, this.places = const {}});

  final Map<String, KTileSize> sizes;
  final Map<String, KSwatchName> swatches;
  final Map<int, TilePlaces> places;

  /// Tile positions for [shown] (each name with its default size) on a board
  /// [columns] wide, placed in [shown]'s order where the folder hasn't been
  /// arranged.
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

  /// Saves [layout] at its width. Tiles not in it keep their places there.
  FolderLayout arranged(KTileLayout layout) => FolderLayout(
    sizes: {...sizes, for (final MapEntry(key: name, value: p) in layout.places.entries) name: p.size},
    swatches: swatches,
    places: _with(layout, places),
  );

  /// Resizes [name] to [size] at every width it's been arranged at, moving
  /// other tiles out of the way.
  FolderLayout resized(String name, KTileSize size, List<(String, KTileSize)> shown) {
    var all = places;
    for (final columns in places.keys) {
      all = _with(layoutFor(columns, shown).resized(name, size), all);
    }
    return FolderLayout(sizes: {...sizes, name: size}, swatches: swatches, places: all);
  }

  /// Sets [name]'s color to [swatch], or back to its default (its kind's or its
  /// icon's) when null.
  FolderLayout recoloured(String name, KSwatchName? swatch) => FolderLayout(
    sizes: sizes,
    swatches: swatch == null ? ({...swatches}..remove(name)) : {...swatches, name: swatch},
    places: places,
  );

  /// Transfers [from]'s size, color and positions to [to], so a renamed item
  /// keeps its tile in place.
  FolderLayout renamed(String from, String to) {
    Map<String, V> moved<V>(Map<String, V> map) => {for (final e in map.entries) e.key == from ? to : e.key: e.value};
    return FolderLayout(
      sizes: moved(sizes),
      swatches: moved(swatches),
      places: {for (final MapEntry(key: columns, value: kept) in places.entries) columns: moved(kept)},
    );
  }

  /// Forgets everything about [name]: its size, color and places.
  FolderLayout forgetting(String name) => FolderLayout(
    sizes: {...sizes}..remove(name),
    swatches: {...swatches}..remove(name),
    places: {
      for (final MapEntry(key: columns, value: kept) in places.entries) columns: {...kept}..remove(name),
    },
  );

  /// Keeps only the entries in [names], forgetting items removed from the
  /// folder.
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

  /// The arranged column count nearest to [columns], preferring the narrower of
  /// two equally near. Null if the folder has never been arranged.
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

  /// Parses a layout as written by [toJson]. Anything unreadable (an unknown
  /// size or color, a bad width or position) is skipped.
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

/// A folder's hidden `.layout.json`, which holds its [FolderLayout].
///
/// More than one app may write it, and each may be running. So a write is an [update]: the change is applied to the file as it
/// is on disk at that moment, not to the copy the app read earlier, and keys
/// this version doesn't know are written back untouched. An app keeping data of
/// its own here does so under a key named for its id.
///
/// {@category Platform}
class FolderLayoutFile {
  FolderLayoutFile(FileSystem fs, String folder)
    : _file = JsonFile(fs.file(fs.path.join(folder, name)), makesFolder: false);

  /// The file's name in the folder.
  static const name = '.layout.json';

  final JsonFile _file;

  /// The layout on disk. Empty if the folder was never arranged, or the file is
  /// unreadable.
  Future<FolderLayout> read() async => FolderLayout.fromJson(await _file.read());

  /// Each file's last update still being made in this isolate, by path.
  static final _updating = <String, Future<void>>{};

  /// Applies [change] to the layout on disk and writes the result, which it
  /// returns. Doesn't recreate the folder if it has been deleted.
  ///
  /// Updates made in this isolate run one after another, so two made at once
  /// can't both read the same version and lose one change. Another process can
  /// still write between this one's read and write; the file is then left as
  /// one of the two wrote it, never broken, since writes are atomic.
  Future<FolderLayout> update(FolderLayout Function(FolderLayout layout) change) {
    final path = _file.file.path;
    final done = (_updating[path] ?? Future<void>.value()).then((_) async {
      final json = await _file.readMap();
      final before = FolderLayout.fromJson(json);
      final layout = change(before);
      // Nothing changed, as when a file with no tile of its own is renamed:
      // nothing is written, so no folder gains a layout it doesn't need.
      if (jsonEncode(layout.toJson()) == jsonEncode(before.toJson())) return layout;
      await _file.write({...json, ...layout.toJson()});
      return layout;
    });
    late final Future<void> tracked;
    tracked = done.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_updating[path], tracked)) _updating.remove(path);
    });
    _updating[path] = tracked;
    return done;
  }
}
