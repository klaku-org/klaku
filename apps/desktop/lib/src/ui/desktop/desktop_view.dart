import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'desktop_state.dart';

/// The desktop: the desk with its windows, the popups over them, and the
/// panel along the foot, listing the windows and the time.
///
/// Each window's content is its program's texture, framed by a title bar
/// where the program draws none. The view shows, after each frame, where
/// every window's content and popup landed ([onContent]), which is how the
/// compositor knows what is under the pointer; and it passes every pointer
/// move on ([onPointerMove]), which a window being moved or resized
/// follows.
class DesktopView extends StatefulWidget {
  const DesktopView({
    required this.state,
    this.onFocus,
    this.onClose,
    this.onMinimize,
    this.onMaximize,
    this.onMoveStart,
    this.onResizeStart,
    this.onPanelPressed,
    this.onPointerDown,
    this.onPointerMove,
    this.onPointerUp,
    this.onDeskSize,
    this.onContent,
    this.onCycle,
    this.onCycleDone,
    this.onSnap,
    super.key,
  });

  final DesktopState state;
  final ValueChanged<int>? onFocus;
  final ValueChanged<int>? onClose;
  final ValueChanged<int>? onMinimize;

  /// Fills the desk with the window, or puts it back.
  final ValueChanged<int>? onMaximize;
  final ValueChanged<int>? onMoveStart;
  final void Function(int id, WindowEdge edge)? onResizeStart;

  /// A window's entry in the panel pressed.
  final ValueChanged<int>? onPanelPressed;

  /// Every press, wherever it lands, after what it landed on had it: a
  /// window taken hold of is moved from there.
  final ValueChanged<Offset>? onPointerDown;
  final ValueChanged<Offset>? onPointerMove;
  final VoidCallback? onPointerUp;

  /// The desk's size, the room windows have, as it is laid out.
  final ValueChanged<Size>? onDeskSize;

  /// Each window's content and each popup, bottom to top, where they were
  /// drawn on the screen.
  final ValueChanged<List<(int, Rect)>>? onContent;

  /// Alt+Tab: the next window in use.
  final VoidCallback? onCycle;

  /// Alt let go, ending an Alt+Tab.
  final VoidCallback? onCycleDone;

  /// Super and an arrow: the window in use filled, held to a half, freed or
  /// put away.
  final ValueChanged<AxisDirection>? onSnap;

  /// The panel's height.
  static const panelHeight = 40.0;

  /// How wide the band round a window is that resizes it.
  static const grips = 6.0;

  @override
  State<DesktopView> createState() => _DesktopViewState();
}

class _DesktopViewState extends State<DesktopView> {
  /// Where each content was last painted, by id.
  final _painted = <int, Rect>{};
  List<(int, Rect)> _shown = const [];
  Size? _deskSize;
  bool _scheduled = false;

  /// Called as a content paints: shown after the frame, once.
  void _paintedAt(int id, Rect rect) {
    _painted[id] = rect;
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _show();
    });
  }

  void _show() {
    final state = widget.state;
    // Bottom to top, as they are stacked: each window, then its parts.
    final ids = [
      for (final w in state.windows)
        if (!w.minimized) ...[w.id, for (final part in w.parts) part.id],
      for (final p in state.popups) p.id,
    ];
    _painted.removeWhere((id, _) => !ids.contains(id));
    final content = [
      for (final id in ids)
        if (_painted[id] case final rect?) (id, rect),
    ];
    if (_same(content, _shown)) return;
    _shown = content;
    widget.onContent?.call(content);
  }

  static bool _same(List<(int, Rect)> a, List<(int, Rect)> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(DesktopView old) {
    super.didUpdateWidget(old);
    // A window closed or minimized paints nothing to say so.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _show();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final colors = KlakuTheme.of(context).colors;
    return Focus(autofocus: true, onKeyEvent: _key, child: _desktop(state, colors));
  }

  /// The desktop's own keys, which the compositor sends it with Super held,
  /// Alt+Tab, and every modifier.
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (event is KeyUpEvent) {
      if (key == LogicalKeyboardKey.altLeft || key == LogicalKeyboardKey.altRight) widget.onCycleDone?.call();
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.tab && keyboard.isAltPressed) {
      widget.onCycle?.call();
      return KeyEventResult.handled;
    }
    if (keyboard.isMetaPressed && event is KeyDownEvent) {
      final direction = switch (key) {
        LogicalKeyboardKey.arrowUp => AxisDirection.up,
        LogicalKeyboardKey.arrowDown => AxisDirection.down,
        LogicalKeyboardKey.arrowLeft => AxisDirection.left,
        LogicalKeyboardKey.arrowRight => AxisDirection.right,
        _ => null,
      };
      if (direction != null) {
        widget.onSnap?.call(direction);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Widget _desktop(DesktopState state, KColors colors) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => widget.onPointerDown?.call(event.position),
      onPointerMove: (event) => widget.onPointerMove?.call(event.position),
      onPointerUp: (_) => widget.onPointerUp?.call(),
      onPointerCancel: (_) => widget.onPointerUp?.call(),
      child: ColoredBox(
        color: colors.canvas,
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  if (size != _deskSize) {
                    _deskSize = size;
                    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDeskSize?.call(size));
                  }
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      for (final window in state.windows)
                        if (!window.minimized) ...[
                          Positioned.fromRect(
                            key: ValueKey(window.id),
                            // The grips' band around the frame: the window's
                            // edges are its program's, the band the desktop's.
                            rect: window.frame.inflate(DesktopView.grips),
                            child: _Window(
                              window: window,
                              onFocus: widget.onFocus,
                              onClose: widget.onClose,
                              onMinimize: widget.onMinimize,
                              onMaximize: widget.onMaximize,
                              onMoveStart: widget.onMoveStart,
                              onResizeStart: widget.onResizeStart,
                              onPainted: _paintedAt,
                            ),
                          ),
                          // Just above their window, under any window above it.
                          for (final part in window.parts) _surface(part),
                        ],
                      for (final popup in state.popups) _surface(popup),
                    ],
                  );
                },
              ),
            ),
            _Panel(windows: state.windows, now: state.now, onPressed: widget.onPanelPressed),
          ],
        ),
      ),
    );
  }
}

extension on _DesktopViewState {
  /// A popup or a part of a window, where it was placed.
  Widget _surface(DesktopSurface surface) => Positioned.fromRect(
    key: ValueKey('surface ${surface.id}'),
    rect: surface.rect,
    child: _Painted(
      id: surface.id,
      onPainted: _paintedAt,
      child: _Content(id: surface.id, live: surface.live, buffer: surface.buffer, crop: surface.crop, title: ''),
    ),
  );
}

/// One window: a title bar where the program draws none, its content, and
/// grips along its edges to resize it by.
class _Window extends StatelessWidget {
  const _Window({
    required this.window,
    required this.onPainted,
    this.onFocus,
    this.onClose,
    this.onMinimize,
    this.onMaximize,
    this.onMoveStart,
    this.onResizeStart,
  });

  final DesktopWindow window;
  final void Function(int id, Rect rect) onPainted;
  final ValueChanged<int>? onFocus;
  final ValueChanged<int>? onClose;
  final ValueChanged<int>? onMinimize;
  final ValueChanged<int>? onMaximize;
  final ValueChanged<int>? onMoveStart;
  final void Function(int id, WindowEdge edge)? onResizeStart;

  @override
  Widget build(BuildContext context) {
    final id = window.id;
    final resize = onResizeStart;
    return Listener(
      // A press anywhere in a window, its program's content too, puts it in
      // use: the compositor gives the shell every press as well.
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (!window.focused) onFocus?.call(id);
      },
      child: ResizeFrame(
        enabled: !window.tiled && resize != null,
        outside: DesktopView.grips,
        onResize: (edge) => resize?.call(id, edge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (window.decorated)
              _TitleBar(
                window: window,
                onClose: onClose == null ? null : () => onClose!(id),
                onMinimize: onMinimize == null ? null : () => onMinimize!(id),
                onMaximize: onMaximize == null ? null : () => onMaximize!(id),
                onMoveStart: onMoveStart == null ? null : () => onMoveStart!(id),
              ),
            Expanded(
              child: _Painted(
                id: id,
                onPainted: onPainted,
                child: _Content(
                  id: id,
                  live: window.live,
                  buffer: window.buffer,
                  crop: window.crop,
                  title: window.title,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The strip across a window's top the desktop draws: its title, which the
/// window moves by, and its minimize, maximize and close.
class _TitleBar extends StatelessWidget {
  const _TitleBar({required this.window, this.onClose, this.onMinimize, this.onMaximize, this.onMoveStart});

  final DesktopWindow window;
  final VoidCallback? onClose;
  final VoidCallback? onMinimize;
  final VoidCallback? onMaximize;
  final VoidCallback? onMoveStart;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return SizedBox(
      height: DesktopWindow.titleHeight,
      child: ColoredBox(
        color: window.focused ? colors.surfaceRaised : colors.background,
        child: Row(
          children: [
            Expanded(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (event.buttons == kPrimaryButton) onMoveStart?.call();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      window.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.label.copyWith(color: window.focused ? colors.ink : colors.inkMuted),
                    ),
                  ),
                ),
              ),
            ),
            if (onMinimize case final minimize?)
              KCaptionButton(
                caption: KCaption.minimize,
                onPressed: minimize,
                semanticIdentifier: 'window.${window.id}.minimize',
              ),
            if (onMaximize case final maximize?)
              KCaptionButton(
                caption: KCaption.maximize,
                onPressed: maximize,
                semanticIdentifier: 'window.${window.id}.maximize',
              ),
            if (onClose case final close?)
              KCaptionButton(
                caption: KCaption.close,
                onPressed: close,
                semanticIdentifier: 'window.${window.id}.close',
              ),
          ],
        ),
      ),
    );
  }
}

/// What a program drew: its texture, cut to the window within it. An
/// invented window, which has none, shows its title.
class _Content extends StatelessWidget {
  const _Content({required this.id, required this.live, required this.buffer, required this.crop, required this.title});

  final int id;
  final bool live;
  final Size buffer;
  final Rect crop;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    if (!live) {
      return ColoredBox(
        color: theme.colors.background,
        child: Center(
          child: Text(title, style: theme.typography.title.copyWith(color: theme.colors.inkFaint)),
        ),
      );
    }
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: buffer.width,
        maxWidth: buffer.width,
        minHeight: buffer.height,
        maxHeight: buffer.height,
        child: Transform.translate(
          offset: -crop.topLeft,
          child: Texture(textureId: id),
        ),
      ),
    );
  }
}

/// The panel: each window, the one in use marked, and the time.
class _Panel extends StatelessWidget {
  const _Panel({required this.windows, required this.now, this.onPressed});

  final List<DesktopWindow> windows;
  final DateTime now;
  final ValueChanged<int>? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final time = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      child: SizedBox(
        height: DesktopView.panelHeight,
        child: Row(
          children: [
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  // In the order they opened, which ids keep, not the order
                  // they are stacked in: an entry stays where it was found.
                  for (final window in [...windows]..sort((a, b) => a.id.compareTo(b.id)))
                    _PanelEntry(window: window, onPressed: onPressed == null ? null : () => onPressed!(window.id)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: KSpace.s16),
              child: Text(time, style: theme.typography.label.copyWith(color: colors.ink)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A window in the panel: its title, underlined in the accent while in use,
/// faint while minimized.
class _PanelEntry extends StatelessWidget {
  const _PanelEntry({required this.window, this.onPressed});

  final DesktopWindow window;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return KPressable(
      onPressed: onPressed,
      selected: window.focused,
      takesFocus: false,
      semanticLabel: window.title,
      semanticIdentifier: 'panel.${window.id}',
      builder: (context, states) => DecoratedBox(
        decoration: BoxDecoration(
          color: states.contains(WidgetState.hovered) ? colors.surfaceSunken : null,
          border: Border(bottom: BorderSide(color: window.focused ? colors.accent : const Color(0x00000000), width: 2)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.s16),
            child: Center(
              widthFactor: 1,
              child: Text(
                window.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.label.copyWith(color: window.minimized ? colors.inkFaint : colors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tells [onPainted] where its child was drawn on the screen, each time it
/// is.
class _Painted extends SingleChildRenderObjectWidget {
  const _Painted({required this.id, required this.onPainted, super.child});

  final int id;
  final void Function(int id, Rect rect) onPainted;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPainted(id, onPainted);

  @override
  void updateRenderObject(BuildContext context, _RenderPainted renderObject) => renderObject
    ..id = id
    ..onPainted = onPainted;
}

class _RenderPainted extends RenderProxyBox {
  _RenderPainted(this.id, this.onPainted);

  int id;
  void Function(int id, Rect rect) onPainted;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    onPainted(id, localToGlobal(Offset.zero) & size);
  }
}
