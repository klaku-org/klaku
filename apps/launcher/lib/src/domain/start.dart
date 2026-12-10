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

  @override
  bool operator ==(Object other) => other is StartTile && other.appId == appId && other.size == size && other.swatch == swatch;

  @override
  int get hashCode => Object.hash(appId, size, swatch);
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
