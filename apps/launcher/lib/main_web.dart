import 'package:file/memory.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/repositories/app_catalog.dart';
import 'src/data/repositories/start_store.dart';
import 'src/data/services/sample_app_source.dart';
import 'src/data/services/start_file.dart';
import 'src/domain/start.dart';
import 'src/ui/home/home_page.dart';
import 'src/ui/home/home_view_model.dart';

/// The web demo: the launcher as it is on a phone, over the sample apps,
/// its start arranged already and kept in memory. Nothing done here
/// leaves the page, and none of it stays.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is a tile's menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();

  final file = StartFile(MemoryFileSystem().file('/launcher/start.json'));
  await file.write(_start);
  final viewModel = HomeViewModel(catalog: AppCatalog(SampleAppSource()), start: StartStore(file))..load();
  runApp(KlakuApp(id: 'launcher', title: 'Klaku Launcher', density: KDensity.comfortable, home: HomePage(viewModel: viewModel)));
}

StartTile _tile(String app, KTileSize size, KSwatchName swatch) => StartTile(appId: 'sample/$app', size: size, swatch: swatch);

/// A start someone has lived with: the apps opened most within reach.
final _start = Start(
  tiles: [
    _tile('phone', KTileSize.medium, KSwatchName.stone),
    _tile('messages', KTileSize.medium, KSwatchName.sky),
    _tile('calendar', KTileSize.wide, KSwatchName.sage),
    _tile('camera', KTileSize.small, KSwatchName.lilac),
    _tile('photos', KTileSize.small, KSwatchName.rose),
    _tile('music', KTileSize.small, KSwatchName.graphite),
    _tile('notes', KTileSize.small, KSwatchName.butter),
    _tile('maps', KTileSize.medium, KSwatchName.sage),
    _tile('weather', KTileSize.small, KSwatchName.sky),
    _tile('clock', KTileSize.small, KSwatchName.stone),
  ],
  places: {
    4: {
      'sample/calendar': (0, 0),
      'sample/maps': (0, 2),
      'sample/weather': (2, 2),
      'sample/clock': (3, 2),
      'sample/notes': (2, 3),
      'sample/music': (3, 3),
      'sample/camera': (0, 4),
      'sample/photos': (1, 4),
      'sample/phone': (0, 5),
      'sample/messages': (2, 5),
    },
  },
);
