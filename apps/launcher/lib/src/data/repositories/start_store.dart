import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/start.dart';
import '../services/start_file.dart';

/// The start screen's tiles, and the rules about them: what a new start
/// holds, that an app is pinned once, that a new pin is small and goes at
/// the end; each change kept in the file at once, so a launcher Android
/// stops comes back as it was.
class StartStore extends ChangeNotifier {
  StartStore(this._file);

  final StartFile _file;
  List<StartTile> _tiles = const [];

  /// The tiles, in order, whether or not their apps are still there: an app
  /// gone for an update comes back to its place.
  List<StartTile> get tiles => _tiles;

  /// Reads the tiles kept, or, where none have been, starts with the apps a
  /// phone is opened for most, from [apps].
  Future<void> load(List<LaunchableApp> apps) async {
    final kept = await _file.read();
    if (kept != null) {
      _tiles = List.unmodifiable(kept);
    } else {
      _tiles = List.unmodifiable(firstTiles(apps));
      await _file.write(_tiles);
    }
    notifyListeners();
  }

  bool isPinned(String appId) => _tiles.any((t) => t.appId == appId);

  Future<void> pin(LaunchableApp app) async {
    if (isPinned(app.id)) return;
    await _set([..._tiles, StartTile(appId: app.id, size: KTileSize.small, swatch: swatchFor(app.id))]);
  }

  Future<void> unpin(String appId) => _set([for (final t in _tiles) if (t.appId != appId) t]);

  Future<void> resize(String appId, KTileSize size) => _change(appId, (t) => t.copyWith(size: size));

  Future<void> recolour(String appId, KSwatchName swatch) => _change(appId, (t) => t.copyWith(swatch: swatch));

  Future<void> _change(String appId, StartTile Function(StartTile) change) =>
      _set([for (final t in _tiles) t.appId == appId ? change(t) : t]);

  Future<void> _set(List<StartTile> tiles) async {
    _tiles = List.unmodifiable(tiles);
    notifyListeners();
    await _file.write(_tiles);
  }
}
