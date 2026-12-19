import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'package:klaku_window/klaku_window.dart' show PresentedWindow;

import 'desk_platform.dart';

/// A simulated desktop in the page: [platform]'s windows with their content,
/// over a plain wallpaper, stacked in the platform's order. Knows nothing about
/// notes.
class Desk extends StatelessWidget {
  const Desk({required this.platform, required this.windows, super.key});

  final DeskPlatform platform;
  final List<PresentedWindow> windows;

  // klaku: a desktop's wallpaper, behind the apps, not part of any app's look.
  static const wallpaper = Color(0xFF5B6470);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          platform.resize(constraints.biggest);
          return Listener(
            // After the window under the pointer has had the press, and maybe
            // handed itself over to be moved.
            onPointerDown: (event) => platform.pointerDown(event.localPosition),
            onPointerMove: (event) => platform.pointerMoved(event.localPosition),
            onPointerUp: (_) => platform.pointerUp(),
            onPointerCancel: (_) => platform.pointerUp(),
            child: ColoredBox(
              color: wallpaper,
              child: ListenableBuilder(
                listenable: platform,
                builder: (context, _) {
                  final shown = {for (final w in windows) w.window: w};
                  return Stack(
                    children: [
                      for (final window in platform.windows)
                        if (shown[window] case final w?) _DeskWindowView(key: w.key, window: window, child: w.child),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DeskWindowView extends StatelessWidget {
  const _DeskWindowView({required this.window, required this.child, super.key});

  final DeskWindow window;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: window,
      // Built once, so a move redraws the frame and not what is in it.
      child: Listener(onPointerDown: (_) => window.activate(), child: child),
      builder: (context, content) => Positioned.fromRect(
        rect: window.rect,
        child: DecoratedBox(
          // The shadow a window manager would draw: a window's on the window in
          // front, an overlay's, shallower, on the rest.
          decoration: BoxDecoration(
            boxShadow: window.isActive ? KlakuTheme.of(context).shadows.window : KlakuTheme.of(context).shadows.overlay,
          ),
          // Sized as a window is: what is in it sees its own size, and is laid
          // out on the grid for it, not the page's.
          child: ClipRect(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(size: window.rect.size),
              child: KLayoutScope(child: content!),
            ),
          ),
        ),
      ),
    );
  }
}
