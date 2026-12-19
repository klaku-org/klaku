import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// What a [KKey] is, which sets its colours: a keyboard's, or a
/// calculator's keypad's.
enum KKeyKind {
  /// What is typed: a letter, a digit. The sunken surface.
  character,

  /// What does something to what is typed: shift, backspace, a page of
  /// symbols. The canvas.
  function,

  /// A function that is on, such as shift for one letter, or an operation
  /// on a keypad. Tinted with the accent.
  tinted,

  /// What finishes: enter, equals, shift locked on. Filled with the accent.
  primary,
}

/// A key of a [KKeys]: what it shows and does, and how many of the
/// columns it spans. [KKey.gap] is room the size of a key, with nothing in
/// it, as the half key at each end of a keyboard's second row.
@immutable
class KKey {
  const KKey({
    required this.child,
    required String this.label,
    this.semanticIdentifier,
    this.span = 1,
    this.kind = KKeyKind.character,
    this.onPressed,
    this.onHeld,
    this.repeats = false,
    this.toggled,
  });

  const KKey.gap([this.span = 1])
    : child = null,
      label = null,
      semanticIdentifier = null,
      kind = KKeyKind.character,
      onPressed = null,
      onHeld = null,
      repeats = false,
      toggled = null;

  /// What is drawn on it, in the ink its [kind] gives: a letter, an icon.
  final Widget? child;

  /// What a screen reader says: "q", "Shift", "Backspace".
  final String? label;

  /// See [KSurface.semanticIdentifier]: `key.q`.
  final String? semanticIdentifier;

  final int span;
  final KKeyKind kind;

  /// Called as the key is let go, or, for a key that [repeats], as it is
  /// pressed and then again while it is held.
  final VoidCallback? onPressed;

  /// Called once the key has been held for [KKeys.hold], in place of
  /// [onPressed]: the space bar held to choose another keyboard.
  final VoidCallback? onHeld;

  /// Whether holding it presses it again and again, every [KKeys.every]
  /// after [KKeys.hold], as backspace does.
  final bool repeats;

  /// For a key that is on or off, such as shift, which it is, for a screen
  /// reader.
  final bool? toggled;

  bool get isGap => child == null;
}

/// Keys set close on the grid, to be typed on: an on-screen keyboard, a
/// keypad.
///
/// Each of [rows] is a list of keys whose spans add up to [columns]; the
/// columns are set [gap] apart, [KLayoutGrid.tight] by default, as the
/// parts of one instrument are, and each row is [rowHeight] tall.
///
/// The keys are touched as one surface, as a keyboard's are: a finger that
/// lands between keys, or in a [KKey.gap], presses the nearest one, and one
/// that slides from a key to the next presses that one instead, and the
/// key is pressed when the finger lifts. A pressed key is filled with the
/// accent, so the finger over it still sees it went in; several fingers press several keys at once.
/// A key never takes the focus: the field being typed into keeps it.
///
/// A screen reader hears each key as a button, which a double tap presses.
class KKeys extends StatefulWidget {
  const KKeys({
    required this.rows,
    required this.columns,
    required this.rowHeight,
    this.gap = KLayoutGrid.tight,
    super.key,
  });

  final List<List<KKey>> rows;
  final int columns;
  final double rowHeight;
  final double gap;

  /// How long a key is held before it does what it does when held, or
  /// starts to repeat.
  static const hold = KMotion.hold;

  /// How often a key that repeats does so, once held.
  static const every = KMotion.repeat;

  @override
  State<KKeys> createState() => _KKeysState();
}

class _KKeysState extends State<KKeys> {
  /// Where each key is, in the order of [KKeys.rows], gaps left out; set
  /// each layout.
  List<(KKey, Rect)> _rects = const [];

  /// The key each finger is pressing.
  final _presses = <int, _Press>{};

  /// The key under a mouse, washed as any control is when hovered.
  int? _hovered;

  void _hover(PointerHoverEvent event) {
    final index = event.kind == PointerDeviceKind.mouse ? _keyAt(event.localPosition) : null;
    if (index != _hovered) setState(() => _hovered = index);
  }

  @override
  void dispose() {
    for (final press in _presses.values) {
      press.timer?.cancel();
    }
    super.dispose();
  }

  List<(KKey, Rect)> _layOut(double width) {
    final gap = widget.gap;
    final column = (width - gap * (widget.columns - 1)) / widget.columns;
    final rects = <(KKey, Rect)>[];
    for (final (r, row) in widget.rows.indexed) {
      assert(
        row.fold(0, (sum, key) => sum + key.span) == widget.columns,
        'Row $r of KKeys does not span ${widget.columns} columns.',
      );
      var at = 0;
      for (final key in row) {
        if (!key.isGap) {
          rects.add((
            key,
            Rect.fromLTWH(
              at * (column + gap),
              r * (widget.rowHeight + gap),
              key.span * column + (key.span - 1) * gap,
              widget.rowHeight,
            ),
          ));
        }
        at += key.span;
      }
    }
    return rects;
  }

  /// The key under [position], or else the nearest: the gaps between keys
  /// belong to the keys either side.
  int? _keyAt(Offset position) {
    int? nearest;
    var best = double.infinity;
    for (final (i, (_, rect)) in _rects.indexed) {
      final dx = (position.dx - position.dx.clamp(rect.left, rect.right)).abs();
      final dy = (position.dy - position.dy.clamp(rect.top, rect.bottom)).abs();
      final distance = dx * dx + dy * dy;
      if (distance < best) (best, nearest) = (distance, i);
    }
    return nearest;
  }

  void _down(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.mouse && event.buttons != kPrimaryMouseButton) return;
    final index = _keyAt(event.localPosition);
    if (index == null) return;
    setState(() => _presses[event.pointer] = _Press(index)..start(this));
  }

  void _move(PointerMoveEvent event) {
    final press = _presses[event.pointer];
    if (press == null || press.pinned) return;
    final index = _keyAt(event.localPosition);
    if (index == null || index == press.index) return;
    // Only off a key, past half a gap, does the finger slide to the next.
    if (_rects[press.index].$2.inflate(widget.gap / 2).contains(event.localPosition)) return;
    press.timer?.cancel();
    setState(
      () => press
        ..index = index
        ..start(this),
    );
  }

  void _up(PointerEvent event, {required bool cancelled}) {
    final press = _presses.remove(event.pointer);
    if (press == null) return;
    press.timer?.cancel();
    setState(() {});
    if (cancelled || press.pinned || press.index >= _rects.length) return;
    final key = _rects[press.index].$1;
    if (!key.repeats) key.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final height = widget.rows.length * widget.rowHeight + (widget.rows.length - 1) * widget.gap;
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _rects = _layOut(constraints.maxWidth);
          // Fewer keys than before under a finger: it presses nothing more.
          for (final pointer in [..._presses.keys]) {
            if (_presses[pointer]!.index >= _rects.length) _presses.remove(pointer)!.timer?.cancel();
          }
          final pressed = {for (final press in _presses.values) press.index};
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            onExit: (_) => setState(() => _hovered = null),
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerHover: _hover,
              onPointerDown: _down,
              onPointerMove: _move,
              onPointerUp: (event) => _up(event, cancelled: false),
              onPointerCancel: (event) => _up(event, cancelled: true),
              child: Stack(
                children: [
                  for (final (i, (key, rect)) in _rects.indexed)
                    Positioned.fromRect(
                      rect: rect,
                      child: Semantics(
                        container: true,
                        button: true,
                        label: key.label,
                        identifier: key.semanticIdentifier,
                        toggled: key.toggled,
                        onTap: key.onPressed,
                        onLongPress: key.onHeld,
                        child: ExcludeSemantics(
                          child: KSurface.part(
                            states: {
                              if (pressed.contains(i)) WidgetState.pressed,
                              if (_hovered == i) WidgetState.hovered,
                            },
                            fillFor: (states) {
                              final (fill, ink) = _colours(colors, key.kind);
                              if (!states.contains(WidgetState.pressed)) {
                                return Color.alphaBlend(colors.stateLayer(states, on: ink), fill);
                              }
                              return key.kind == KKeyKind.primary
                                  ? Color.alphaBlend(colors.stateLayer(states, on: colors.onAccent), fill)
                                  : colors.accent;
                            },
                            inkFor: (states) =>
                                states.contains(WidgetState.pressed) ? colors.onAccent : _colours(colors, key.kind).$2,
                            alignment: Alignment.center,
                            child: key.child!,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static (Color, Color) _colours(KColors colors, KKeyKind kind) => switch (kind) {
    KKeyKind.character => (colors.surfaceSunken, colors.ink),
    KKeyKind.function => (colors.canvas, colors.ink),
    KKeyKind.tinted => (colors.accentSubtle, colors.accentInk),
    KKeyKind.primary => (colors.accent, colors.onAccent),
  };
}

/// A finger on a key: which, as an index into the keys laid out, so a key
/// drawn again (shift changing every letter) is still the one pressed.
class _Press {
  _Press(this.index);

  int index;

  /// Whether the key stays pressed whatever the finger does, and is not
  /// pressed again as it lifts: one held, or one that repeats.
  bool pinned = false;

  Timer? timer;

  void start(_KKeysState state) {
    final key = state._rects[index].$1;
    pinned = key.repeats;
    if (key.repeats) {
      key.onPressed?.call();
      timer = Timer(KKeys.hold, () {
        timer = Timer.periodic(KKeys.every, (_) => state._rects[index].$1.onPressed?.call());
      });
    } else if (key.onHeld != null) {
      timer = Timer(KKeys.hold, () {
        pinned = true;
        state._rects[index].$1.onHeld?.call();
      });
    }
  }
}
