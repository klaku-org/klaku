import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/repositories/app_catalog.dart';
import '../../data/repositories/start_store.dart';
import '../../data/services/environment.dart';
import '../../data/services/home_button.dart';
import '../../domain/app.dart';
import '../../domain/start.dart';
import 'home_state.dart';

/// What the home screen shows: every app, the tiles pinned to start, and
/// what the apps list is filtered by; and when to go back to start.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._catalog, required this._start, HomeButton home = const NoHomeButton()}) {
    _catalog.addListener(_appsChanged);
    _start.addListener(notifyListeners);
    _home = home.presses.listen((_) {
      search('');
      _toStart.add(null);
    });
  }

  /// Home over [environment]'s apps, start and Home button.
  HomeViewModel.over(LauncherEnvironment environment)
      : this(catalog: AppCatalog(environment.apps), start: StartStore(environment.start), home: environment.home);

  final AppCatalog _catalog;
  final StartStore _start;
  late final StreamSubscription<void> _home;
  final _toStart = StreamController<void>.broadcast();

  String _query = '';

  /// An event each time home should show start again: the Home button
  /// pressed while home is showing.
  Stream<void> get toStart => _toStart.stream;

  bool get loaded => _catalog.loaded;

  /// Every app, by name.
  List<LaunchableApp> get apps => _catalog.apps;

  /// The apps with a word in their name that starts with the query, by
  /// name: "ca" finds Calculator and Camera, not Podcasts.
  List<LaunchableApp> get found {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return apps;
    return [
      for (final app in apps)
        if (app.label.toLowerCase().split(RegExp(r'\s+')).any((word) => word.startsWith(query))) app,
    ];
  }

  String get query => _query;

  /// The start screen's tiles, each with its app, in order; a tile whose
  /// app is not there now is left out.
  List<(StartTile, LaunchableApp)> get tiles {
    final byId = {for (final app in apps) app.id: app};
    return [
      for (final tile in _start.tiles)
        if (byId[tile.appId] case final app?) (tile, app),
    ];
  }

  /// A tile on start, with its app; none where the app is not there now.
  (StartTile, LaunchableApp)? tile(String appId) {
    final tile = _start.tile(appId);
    final app = apps.where((a) => a.id == appId).firstOrNull;
    return tile == null || app == null ? null : (tile, app);
  }

  /// Where start's tiles are, on a start [columns] wide.
  KTileLayout layoutFor(int columns) => _start.layoutFor(columns);

  /// Keeps start as it has been arranged.
  Future<void> arrange(KTileLayout layout) => _start.arrange(layout);

  bool isPinned(LaunchableApp app) => _start.isPinned(app.id);

  /// What home shows now, for the view to draw.
  HomeState get state => HomeState(apps: found, tiles: tiles, layoutOf: layoutFor);

  // The apps changed: tiles of apps gone are put away, and those of apps
  // back return to their places.
  void _appsChanged() {
    _start.present({for (final app in apps) app.id});
    notifyListeners();
  }

  /// Reads the apps, then the tiles kept, or a first start from the apps.
  Future<void> load() async {
    await _catalog.load();
    await _start.load(_catalog.apps);
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> launch(LaunchableApp app) => _catalog.launch(app);

  Future<void> pin(LaunchableApp app) => _start.pin(app);
  Future<void> unpin(String appId) => _start.unpin(appId);
  Future<void> resize(String appId, KTileSize size) => _start.resize(appId, size);
  Future<void> recolour(String appId, KSwatchName swatch) => _start.recolour(appId, swatch);

  @override
  void dispose() {
    _catalog.removeListener(_appsChanged);
    _start.removeListener(notifyListeners);
    _home.cancel();
    _toStart.close();
    super.dispose();
  }
}
