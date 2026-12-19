import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import 'desktop_state.dart';

/// The desktop: the desk with its windows, the popups above them, and the panel
/// along the bottom listing the windows and the time.
///
/// Each window's content is its program's texture, or the widget [content]
/// gives for it, framed by a title bar if the program doesn't draw one. After
/// each frame the view reports where every
/// window's content and popup was drawn ([onContent]), which is how the
/// compositor knows what's under the pointer. It also forwards every pointer
/// move ([onPointerMove]), which a window being moved or resized follows.
class DesktopView extends StatefulWidget {
  const DesktopView({
    required this.state,
    this.content,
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

  /// The widget a window shows, by window id, where the shell hosts the app
  /// itself rather than showing another program's texture. Null for a window
  /// it doesn't host. A minimized window's widget stays mounted, so the app
  /// keeps its state.
  final Widget? Function(int id)? content;

  final ValueChanged<int>? onFocus;
  final ValueChanged<int>? onClose;
  final ValueChanged<int>? onMinimize;

  /// Maximizes the window, or restores it.
  final ValueChanged<int>? onMaximize;
  final ValueChanged<int>? onMoveStart;
  final void Function(int id, WindowEdge edge)? onResizeStart;

  /// Called when a window's panel entry is pressed.
  final ValueChanged<int>? onPanelPressed;

  /// Called for every press, wherever it lands, after the widget under it has
  /// handled it. A window grabbed by its title bar or a grip is moved from this
  /// point.
  final ValueChanged<Offset>? onPointerDown;
  final ValueChanged<Offset>? onPointerMove;
  final VoidCallback? onPointerUp;

  /// Reports the desk's size, the room available to windows, whenever it's laid
  /// out.
  final ValueChanged<Size>? onDeskSize;

  /// Reports where each window's content and each popup was drawn on screen,
  /// bottom to top.
  final ValueChanged<List<(int, Rect)>>? onContent;

  /// Alt+Tab: focus the next window.
  final VoidCallback? onCycle;

  /// Alt released, ending an Alt+Tab.
  final VoidCallback? onCycleDone;

  /// Super+arrow on the focused window: maximize, tile to a half, untile, or
  /// minimize.
  final ValueChanged<AxisDirection>? onSnap;

  static const panelHeight = 40.0;

  /// Width of the band around a window that resizes it.
  static const grips = 6.0;

  @override
  State<DesktopView> createState() => _DesktopViewState();
}

class _DesktopViewState extends State<DesktopView> {
  /// Where each content area was last painted, by id.
  final _painted = <int, Rect>{};
  List<(int, Rect)> _shown = const [];
  Size? _deskSize;
  bool _scheduled = false;

  /// Records where a content area painted, and schedules a single report after
  /// the frame.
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

  /// Handles the desktop's own shortcuts, which the compositor sends while
  /// Super is held, plus Alt+Tab and all modifier keys.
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
                      for (final window in state.windows) ...[
                        Positioned.fromRect(
                          key: ValueKey(window.id),
                          // The grips' band around the frame: the window's
                          // edges are its program's, the band the desktop's.
                          rect: window.frame.inflate(DesktopView.grips),
                          // Hidden while minimized rather than removed, so a
                          // hosted app keeps its state.
                          child: Visibility(
                            visible: !window.minimized,
                            maintainState: true,
                            child: _Window(
                              window: window,
                              hosted: widget.content?.call(window.id),
                              onFocus: widget.onFocus,
                              onClose: widget.onClose,
                              onMinimize: widget.onMinimize,
                              onMaximize: widget.onMaximize,
                              onMoveStart: widget.onMoveStart,
                              onResizeStart: widget.onResizeStart,
                              onPainted: _paintedAt,
                            ),
                          ),
                        ),
                        // Just above their window, under any window above it.
                        if (!window.minimized)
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
  /// A popup or window part, at its placed position.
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

/// One window: a title bar if the program doesn't draw one, its content, and
/// resize grips along its edges.
class _Window extends StatelessWidget {
  const _Window({
    required this.window,
    required this.onPainted,
    this.hosted,
    this.onFocus,
    this.onClose,
    this.onMinimize,
    this.onMaximize,
    this.onMoveStart,
    this.onResizeStart,
  });

  final DesktopWindow window;
  final void Function(int id, Rect rect) onPainted;

  /// The app the shell hosts in this window, shown in place of a texture.
  final Widget? hosted;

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
                child: hosted != null
                    ? _HostedFocus(focused: window.focused, child: hosted!)
                    : _Content(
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

/// The title bar the desktop draws across a window's top: its title, which
/// drags the window, and minimize, maximize and close buttons.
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

/// What the program drew: its texture, cropped to the window area. An invented
/// window, which has no texture, shows its title instead.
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

/// A hosted app's keys: its focus scope takes the keyboard whenever its window
/// becomes the focused one, however that happened (a press, the panel,
/// Alt+Tab), as a program's window does in the compositor.
class _HostedFocus extends StatefulWidget {
  const _HostedFocus({required this.focused, required this.child});

  final bool focused;
  final Widget child;

  @override
  State<_HostedFocus> createState() => _HostedFocusState();
}

class _HostedFocusState extends State<_HostedFocus> {
  final _scope = FocusScopeNode(debugLabel: 'hosted window');

  @override
  void initState() {
    super.initState();
    if (widget.focused) _take();
  }

  @override
  void didUpdateWidget(_HostedFocus old) {
    super.didUpdateWidget(old);
    if (widget.focused && !old.focused) _take();
  }

  /// After the frame, so a press inside the app that focused the window keeps
  /// the focus it gave its own field.
  void _take() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && widget.focused && !_scope.hasFocus) _scope.requestFocus();
  });

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusScope(node: _scope, child: widget.child);
}

/// The panel: every window, the focused one marked, and the time.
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

/// A window's panel entry: its title, underlined in the accent while focused,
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

/// Reports to [onPainted] where its child was drawn on screen, every time it
/// paints.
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
