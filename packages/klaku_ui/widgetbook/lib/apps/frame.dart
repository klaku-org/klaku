import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A desktop app's window, as its apps open them.
const window = Size(360, 560);

/// A phone held upright.
const phone = Size(400, 800);

/// One screen of an app at [size], the size it is drawn at, ruled round,
/// and made smaller where the Widgetbook has less room than that.
Widget framed(Size size, Widget screen) => Builder(
      builder: (context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(KSpace.s16),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(border: Border.all(color: KlakuTheme.of(context).colors.rule)),
              child: SizedBox.fromSize(size: size, child: ClipRect(child: screen)),
            ),
          ),
        ),
      ),
    );

/// A press a story does nothing with.
void ignore([Object? _, Object? _]) {}

/// A picture to stand for someone's wallpaper: colour fields, light and
/// dark, to read words over.
const sampleWallpaper = AssetImage('assets/wallpaper.png');
