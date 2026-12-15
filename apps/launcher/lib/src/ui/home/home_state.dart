import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/start.dart';

/// What the home screen shows, as values: the apps listed and start's
/// tiles, and where they are. `HomeViewModel.state` is it now; a story
/// makes one.
@immutable
class HomeState {
  const HomeState({this.apps = const [], this.tiles = const [], required this.layoutOf});

  /// The apps listed, by name: every app, or those the search finds.
  final List<LaunchableApp> apps;

  /// Start's tiles, each with its app, in order.
  final List<(StartTile, LaunchableApp)> tiles;

  /// Where start's tiles are, on a start that many columns wide.
  final KTileLayout Function(int columns) layoutOf;

  /// A tile on start, with its app; none where it is not on start.
  (StartTile, LaunchableApp)? tile(String appId) => tiles.where((t) => t.$1.appId == appId).firstOrNull;

  bool isPinned(LaunchableApp app) => tile(app.id) != null;
}
