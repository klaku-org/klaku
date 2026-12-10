import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/start.dart';
import '../services/start_file.dart';

/// The start screen's tiles and where they are, and the rules about them:
/// what a new start holds, that an app is pinned once, that a new pin is
/// small and goes in a row of its own at the foot; each change kept in the
/// file at once, so a launcher Android stops comes back as it was.
///
/// Where tiles are is kept for each count of columns start has been
/// arranged on: turning a phone sideways never rearranges the start it has
/// upright. A width not yet arranged on is worked out from the nearest one
/// that has been ([KTileLayout.fitted]), and kept only once arranged.
///
/// A tile whose app is not there, as while it is updated, is kept, with its
/// places, and not shown; when the app comes back, so does its tile, to its
/// place, pushing down what moved in meanwhile.
class StartStore extends ChangeNotifier {
  StartStore(this._file);

  final StartFile _file;
  List<StartTile> _tiles = const [];
  Map<int, StartPlaces> _places = const {};

  /// The apps there are now; every tile's, until told.
  Set<String>? _present;

  /// The tiles, in the order they were pinned, whether or not their apps
  /// are there now.
  List<StartTile> get tiles => _tiles;

  /// The counts of columns start has been arranged on.
  Iterable<int> get arranged => _places.keys;

  /// Reads the start kept, or, where none has been, starts with the apps a
  /// phone is opened for most, from [apps]; and shows the tiles of [apps].
  Future<void> load(List<LaunchableApp> apps) async {
    final kept = await _file.read();
    _present = {for (final app in apps) app.id};
    if (kept != null) {
      _tiles = List.unmodifiable(kept.tiles);
      _places = Map.unmodifiable(kept.places);
    } else {
      _tiles = List.unmodifiable(firstTiles(apps));
      _places = const {};
      await _write();
    }
    notifyListeners();
  }

  bool isPinned(String appId) => _tiles.any((t) => t.appId == appId);

  StartTile? tile(String appId) => _tiles.where((t) => t.appId == appId).firstOrNull;

  /// Where the tiles of the apps there now are, on a start [columns] wide.
  KTileLayout layoutFor(int columns) {
    final shown = [for (final t in _tiles) if (_present?.contains(t.appId) ?? true) t];
    final kept = _places[columns];
    if (kept != null) {
      var layout = KTileLayout(columns, {
        for (final t in shown)
          if (kept[t.appId] case (final column, final row)) t.appId: KTilePlace(t.size, column, row),
      });
      // A tile with no place here, as from a file written by hand, goes at the foot.
      for (final t in shown) {
        layout = layout.added(t.appId, t.size);
      }
      // Rows only a tile now away was in are not left as a blank band.
      return layout.settled().collapsed();
    }
    final nearest = _nearest(columns);
    if (nearest != null) return layoutFor(nearest).fitted(columns);
    return KTileLayout.packed(columns, [for (final t in shown) (t.appId, t.size)]);
  }

  /// Keeps [layout] as start at its width; tiles away keep their places.
  Future<void> arrange(KTileLayout layout) async {
    _places = _with(layout);
    notifyListeners();
    await _write();
  }

  /// The apps there are now: a tile whose app has come back returns to its
  /// place, pushing down what moved in while it was away.
  Future<void> present(Set<String> appIds) async {
    final before = _present;
    if (before == null || setEquals(before, appIds)) {
      _present = appIds;
      return;
    }
    final back = [for (final t in _tiles) if (appIds.contains(t.appId) && !before.contains(t.appId)) t];
    if (back.isEmpty) {
      // Gone, a tile keeps its places untouched, for when it comes back.
      _present = appIds;
      notifyListeners();
      return;
    }
    var places = _places;
    for (final columns in _places.keys) {
      var layout = layoutFor(columns);
      for (final t in back) {
        if (_places[columns]![t.appId] case (final column, final row)) {
          layout = layout.placed(t.appId, t.size, column, row);
        }
      }
      places = _with(layout, into: places);
    }
    _present = appIds;
    _places = places;
    notifyListeners();
    if (_places.isNotEmpty) await _write();
  }

  Future<void> pin(LaunchableApp app) async {
    if (isPinned(app.id)) return;
    final tile = StartTile(appId: app.id, size: KTileSize.small, swatch: swatchFor(app.id));
    _places = _changed((layout) => layout.added(app.id, tile.size));
    _tiles = List.unmodifiable([..._tiles, tile]);
    notifyListeners();
    await _write();
  }

  Future<void> unpin(String appId) async {
    _places = {
      for (final MapEntry(key: columns, value: places) in _changed((layout) => layout.removed(appId)).entries)
        columns: {...places}..remove(appId),
    };
    _tiles = List.unmodifiable([for (final t in _tiles) if (t.appId != appId) t]);
    notifyListeners();
    await _write();
  }

  Future<void> resize(String appId, KTileSize size) async {
    _places = _changed((layout) => layout.resized(appId, size));
    _tiles = List.unmodifiable([for (final t in _tiles) t.appId == appId ? t.copyWith(size: size) : t]);
    notifyListeners();
    await _write();
  }

  Future<void> recolour(String appId, KSwatchName swatch) async {
    _tiles = List.unmodifiable([for (final t in _tiles) t.appId == appId ? t.copyWith(swatch: swatch) : t]);
    notifyListeners();
    await _write();
  }

  /// The places, [change] made to start at each width it has been arranged on.
  Map<int, StartPlaces> _changed(KTileLayout Function(KTileLayout) change) {
    var places = _places;
    for (final columns in _places.keys) {
      places = _with(change(layoutFor(columns)), into: places);
    }
    return places;
  }

  /// [into], or the places kept, with [layout]'s at its width; the places of
  /// tiles away from it kept as they were.
  Map<int, StartPlaces> _with(KTileLayout layout, {Map<int, StartPlaces>? into}) {
    final all = into ?? _places;
    final away = {
      for (final MapEntry(key: app, value: at) in (all[layout.columns] ?? const <String, (int, int)>{}).entries)
        if (!layout.places.containsKey(app)) app: at,
    };
    return Map.unmodifiable({
      ...all,
      layout.columns: {...away, for (final MapEntry(key: app, value: p) in layout.places.entries) app: (p.column, p.row)},
    });
  }

  /// The count of columns arranged on nearest [columns], the narrower of two
  /// as near; none when start has not been arranged.
  int? _nearest(int columns) {
    int? nearest;
    for (final c in _places.keys) {
      if (nearest == null || (c - columns).abs() < (nearest - columns).abs() || ((c - columns).abs() == (nearest - columns).abs() && c < nearest)) {
        nearest = c;
      }
    }
    return nearest;
  }

  Future<void> _write() => _file.write(Start(tiles: _tiles, places: _places));
}
