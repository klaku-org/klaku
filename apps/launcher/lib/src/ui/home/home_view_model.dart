import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/services/app_source.dart';
import '../../domain/app.dart';
import '../../domain/start.dart';

/// The launcher's state: every app, the tiles pinned to start, and what the
/// apps list is filtered by.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._source});

  final AppSource _source;

  List<LaunchableApp> _apps = const [];
  List<StartTile> _tiles = const [];
  String _query = '';
  bool _loaded = false;

  bool get loaded => _loaded;

  /// Every app, by name.
  List<LaunchableApp> get apps => _apps;

  /// The apps with a word in their name that starts with the query, by
  /// name: "ca" finds Calculator and Camera, not Podcasts.
  List<LaunchableApp> get found {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _apps;
    return [
      for (final app in _apps)
        if (app.label.toLowerCase().split(RegExp(r'\s+')).any((word) => word.startsWith(query))) app,
    ];
  }

  String get query => _query;

  /// The start screen's tiles, each with its app, in order; a tile whose
  /// app has gone is left out.
  List<(StartTile, LaunchableApp)> get tiles {
    final byId = {for (final app in _apps) app.id: app};
    return [
      for (final tile in _tiles)
        if (byId[tile.appId] case final app?) (tile, app),
    ];
  }

  bool isPinned(LaunchableApp app) => _tiles.any((t) => t.appId == app.id);

  Future<void> load() async {
    final apps = await _source.apps();
    apps.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    _apps = List.unmodifiable(apps);
    if (!_loaded) _tiles = firstTiles(_apps);
    _loaded = true;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> launch(LaunchableApp app) => _source.launch(app);

  void pin(LaunchableApp app) {
    if (isPinned(app)) return;
    _tiles = [..._tiles, StartTile(appId: app.id, size: KTileSize.small, swatch: swatchFor(app.id))];
    notifyListeners();
  }

  void unpin(String appId) {
    _tiles = [for (final t in _tiles) if (t.appId != appId) t];
    notifyListeners();
  }

  void resize(String appId, KTileSize size) => _change(appId, (t) => t.copyWith(size: size));

  void recolour(String appId, KSwatchName swatch) => _change(appId, (t) => t.copyWith(swatch: swatch));

  void _change(String appId, StartTile Function(StartTile) change) {
    _tiles = [for (final t in _tiles) t.appId == appId ? change(t) : t];
    notifyListeners();
  }
}
