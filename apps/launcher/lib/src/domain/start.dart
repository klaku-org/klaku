import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'app.dart';

/// An app pinned to the start screen: which app, how big, in what colour.
@immutable
class StartTile {
  const StartTile({required this.appId, required this.size, required this.swatch});

  final String appId;
  final KTileSize size;
  final KSwatchName swatch;

  StartTile copyWith({KTileSize? size, KSwatchName? swatch}) =>
      StartTile(appId: appId, size: size ?? this.size, swatch: swatch ?? this.swatch);

  Map<String, Object> toJson() => {'app': appId, 'size': size.name, 'swatch': swatch.name};

  /// A tile as [toJson] wrote it, or null where it cannot be read: a size
  /// or a colour this version does not know.
  static StartTile? fromJson(Object? json) {
    if (json case {'app': final String app, 'size': final String size, 'swatch': final String swatch}) {
      final s = KTileSize.values.where((v) => v.name == size).firstOrNull;
      final c = KSwatchName.values.where((v) => v.name == swatch).firstOrNull;
      if (s != null && c != null) return StartTile(appId: app, size: s, swatch: c);
    }
    return null;
  }

  @override
  bool operator ==(Object other) => other is StartTile && other.appId == appId && other.size == size && other.swatch == swatch;

  @override
  int get hashCode => Object.hash(appId, size, swatch);
}

/// Each tile's top-left cell, by app, on a start arranged at one width.
typedef StartPlaces = Map<String, (int, int)>;

/// The start screen as it is kept: the tiles, and, for each count of
/// columns start has been arranged on, where each tile was put. A width
/// start has not been arranged on has no places: they are worked out from
/// the nearest one that has, or, with none, from the tiles' order.
@immutable
class Start {
  const Start({required this.tiles, this.places = const {}});

  final List<StartTile> tiles;
  final Map<int, StartPlaces> places;

  Map<String, Object> toJson() => {
        'tiles': [for (final tile in tiles) tile.toJson()],
        'places': {
          for (final MapEntry(key: columns, value: places) in places.entries)
            '$columns': {for (final MapEntry(key: app, value: (column, row)) in places.entries) app: [column, row]},
        },
      };

  /// A start as [toJson] wrote it, or as the first version did, with no
  /// places; null where there are no tiles to read. What cannot be read is
  /// left out: a tile, a width, a place.
  static Start? fromJson(Object? json) {
    if (json case {'tiles': final List<Object?> tiles}) {
      final places = <int, StartPlaces>{};
      if (json case {'places': final Map<String, Object?> widths}) {
        for (final MapEntry(key: columns, value: kept) in widths.entries) {
          final count = int.tryParse(columns);
          if (count == null || count < 1 || kept is! Map<String, Object?>) continue;
          places[count] = {
            for (final MapEntry(key: app, value: at) in kept.entries)
              if (at case [final int column, final int row]) app: (column, row),
          };
        }
      }
      return Start(tiles: [for (final tile in tiles) ?StartTile.fromJson(tile)], places: places);
    }
    return null;
  }
}

/// The colour an app is given until someone chooses one: the same every
/// time for the same app, spread over the swatches.
KSwatchName swatchFor(String appId) {
  const swatches = [KSwatchName.sky, KSwatchName.sage, KSwatchName.butter, KSwatchName.rose, KSwatchName.lilac, KSwatchName.stone];
  final sum = appId.codeUnits.fold(0, (sum, unit) => (sum * 31 + unit) & 0x7fffffff);
  return swatches[sum % swatches.length];
}

/// What a new start screen holds: the apps a phone is opened for most,
/// found by their names, the first two medium and the rest small; or, where
/// none is found, the first few apps.
List<StartTile> firstTiles(List<LaunchableApp> apps) {
  const wanted = [
    ['phone', 'dialer'],
    ['messag', 'sms'],
    ['camera'],
    ['browser', 'chrome', 'firefox'],
    ['calendar'],
    ['photo', 'gallery'],
  ];
  final chosen = <LaunchableApp>[];
  for (final names in wanted) {
    for (final app in apps) {
      final label = app.label.toLowerCase();
      if (!chosen.contains(app) && names.any(label.contains)) {
        chosen.add(app);
        break;
      }
    }
  }
  if (chosen.isEmpty) chosen.addAll(apps.take(wanted.length));
  return [
    for (final (i, app) in chosen.indexed)
      StartTile(appId: app.id, size: i < 2 ? KTileSize.medium : KTileSize.small, swatch: swatchFor(app.id)),
  ];
}
