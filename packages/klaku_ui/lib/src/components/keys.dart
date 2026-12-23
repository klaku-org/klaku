import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../foundation/colors.dart';
import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// A [KKey]'s kind, which decides its colors: a keyboard's or a calculator
/// keypad's keys.
///
/// {@category Buttons and inputs}
enum KKeyKind {
  /// A key that types: a letter, a digit. On the sunken surface.
  character,

  /// A key that modifies input: shift, backspace, a symbols page. On the
  /// canvas.
  function,

  /// A function that's active, such as shift for one letter, or an operator on
  /// a keypad. Tinted with the accent.
  tinted,

  /// A key that completes input: enter, equals, or shift locked on. Filled with
  /// the accent.
  primary,
}

/// A key in a [KKeys]: what it shows and does, and how many columns it spans.
/// [KKey.gap] is empty space the size of a key, like the half key at each end
/// of a keyboard's second row.
///
/// {@category Buttons and inputs}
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

  /// What's drawn on the key, in its [kind]'s ink: a letter, an icon.
  final Widget? child;

  /// The screen reader label, e.g. "q", "Shift", "Backspace".
  final String? label;

  /// See [KSurface.semanticIdentifier], e.g. `key.q`.
  final String? semanticIdentifier;

  final int span;
  final KKeyKind kind;

  /// Called when the key is released, or for a key that [repeats], when pressed
  /// and then repeatedly while held.
  final VoidCallback? onPressed;

  /// Called once the key has been held for [KKeys.hold], instead of
  /// [onPressed]: e.g. the space bar held to switch keyboards.
  final VoidCallback? onHeld;

  /// Whether holding the key repeats it every [KKeys.every] after [KKeys.hold],
  /// like backspace.
  final bool repeats;

  /// For an on/off key such as shift, its state, for screen readers.
  final bool? toggled;

  bool get isGap => child == null;
}

/// Keys set close together on the grid for typing: an on-screen keyboard or a
/// keypad.
///
/// Each of [rows] is a list of keys whose spans add up to [columns]. Columns
/// are [gap] apart ([KLayoutGrid.tight] by default, as for parts of one
/// control), and each row is [rowHeight] tall.
///
/// The keys act as one touch surface, like a phone keyboard: a finger landing
/// between keys, or in a [KKey.gap], presses the nearest key; a finger sliding
/// from one key to the next presses the new one instead; and a key fires when
/// the finger lifts. A pressed key fills with the accent, so it's visible under
/// the finger, and several fingers can press several keys at once. Keys never
/// take focus: the field being typed into keeps it.
///
/// Screen readers announce each key as a button, activated with a double tap.
///
/// {@category Buttons and inputs}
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

  /// How long a key must be held before its hold action fires, or it starts
  /// repeating.
  static const hold = KMotion.hold;

  /// The repeat interval of a repeating key, once held.
  static const every = KMotion.repeat;

  @override
  State<KKeys> createState() => _KKeysState();
}

class _KKeysState extends State<KKeys> {
  /// The rectangle of each key, in [KKeys.rows] order, excluding gaps. Updated
  /// on each layout.
  List<(KKey, Rect)> _rects = const [];

  /// The key each finger is pressing.
  final _presses = <int, _Press>{};

  /// The key under the mouse, which gets the standard hover overlay.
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

  /// The key under [position], or else the nearest one: gaps between keys
  /// belong to the keys on either side.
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

/// A finger on a key, identified by index into the laid-out keys, so a key
/// that's redrawn (e.g. shift changing every letter) is still the one being
/// pressed.
class _Press {
  _Press(this.index);

  int index;

  /// Whether the key stays pressed regardless of finger movement and won't fire
  /// again on lift: a held key, or one that repeats.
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
