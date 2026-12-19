import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// The size of a desktop app's window as it opens.
const window = Size(360, 560);

/// A phone in portrait orientation.
const phone = Size(400, 800);

/// Shows an app screen at [size], with a border, scaled down where the
/// Widgetbook has less room.
Widget framed(Size size, Widget screen) => Builder(
  builder: (context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(KSpace.s16),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: Border.all(color: KlakuTheme.of(context).colors.rule)),
          child: SizedBox.fromSize(
            size: size,
            child: ClipRect(child: screen),
          ),
        ),
      ),
    ),
  ),
);

/// A no-op callback for stories.
void ignore([Object? _, Object? _]) {}

/// A sample wallpaper: color fields, light and dark, to check text legibility
/// over.
const sampleWallpaper = AssetImage('assets/wallpaper.png');
