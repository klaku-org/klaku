import 'package:flutter/widgets.dart';
import 'package:klaku_launcher/views.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// Klaku Launcher's home screen: start, and a swipe across, every app.
final launcher = WidgetbookFolder(name: 'Launcher', children: [
  WidgetbookComponent(name: 'HomeView', useCases: [
    WidgetbookUseCase(name: 'start lived with', builder: (context) => framed(phone, _home(_lived))),
    WidgetbookUseCase(name: 'a new start', builder: (context) => framed(phone, _home(_new))),
    WidgetbookUseCase(name: 'no apps yet', builder: (context) => framed(phone, _home(const []))),
  ]),
]);

Widget _home(List<StartTile> tiles) {
  final byId = {for (final app in _apps) app.id: app};
  return HomeView(
    state: HomeState(
      apps: _apps,
      tiles: [for (final tile in tiles) (tile, byId[tile.appId]!)],
      layoutOf: (columns) => KTileLayout.packed(columns, [for (final tile in tiles) (tile.appId, tile.size)]),
    ),
    onLaunch: ignore,
    onSearch: ignore,
    onArrange: ignore,
    onPin: ignore,
    onUnpin: ignore,
    onResize: ignore,
    onRecolour: ignore,
  );
}

const _apps = [
  LaunchableApp(id: 'browser', label: 'Browser', icon: GlyphIcon(KIcons.globe)),
  LaunchableApp(id: 'calculator', label: 'Calculator', icon: GlyphIcon(KIcons.calculator)),
  LaunchableApp(id: 'calendar', label: 'Calendar', icon: GlyphIcon(KIcons.calendar)),
  LaunchableApp(id: 'camera', label: 'Camera', icon: GlyphIcon(KIcons.camera)),
  LaunchableApp(id: 'clock', label: 'Clock', icon: GlyphIcon(KIcons.clock)),
  LaunchableApp(id: 'mail', label: 'Mail', icon: GlyphIcon(KIcons.mail)),
  LaunchableApp(id: 'maps', label: 'Maps', icon: GlyphIcon(KIcons.map)),
  LaunchableApp(id: 'messages', label: 'Messages', icon: GlyphIcon(KIcons.messageSquare)),
  LaunchableApp(id: 'music', label: 'Music', icon: GlyphIcon(KIcons.music)),
  LaunchableApp(id: 'notes', label: 'Notes', icon: GlyphIcon(KIcons.stickyNote)),
  LaunchableApp(id: 'phone', label: 'Phone', icon: GlyphIcon(KIcons.phone)),
  LaunchableApp(id: 'photos', label: 'Photos', icon: GlyphIcon(KIcons.image)),
];

StartTile _tile(String app, KTileSize size, [KSwatchName? swatch]) => StartTile(appId: app, size: size, swatch: swatch ?? swatchFor(app));

/// The apps opened most, arranged within reach.
final _lived = [
  _tile('calendar', KTileSize.wide, KSwatchName.sage),
  _tile('maps', KTileSize.medium, KSwatchName.sage),
  _tile('clock', KTileSize.small, KSwatchName.stone),
  _tile('notes', KTileSize.small, KSwatchName.butter),
  _tile('music', KTileSize.small, KSwatchName.graphite),
  _tile('camera', KTileSize.small, KSwatchName.lilac),
  _tile('photos', KTileSize.small, KSwatchName.rose),
  _tile('phone', KTileSize.medium, KSwatchName.stone),
  _tile('messages', KTileSize.medium, KSwatchName.sky),
];

/// What a first start holds: the phone's first two medium, the rest small.
final _new = [
  _tile('phone', KTileSize.medium),
  _tile('messages', KTileSize.medium),
  _tile('camera', KTileSize.small),
  _tile('browser', KTileSize.small),
  _tile('calendar', KTileSize.small),
  _tile('photos', KTileSize.small),
];
