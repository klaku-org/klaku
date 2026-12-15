import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';

/// Metro's dots, running along the width they are given in [color], for
/// something under way whose length is not known: [KProgress]'s, and a
/// button's while what it started runs. With reduced motion they stand
/// still in the middle and pulse.
class RunningDots extends StatefulWidget {
  const RunningDots({required this.color, super.key});

  final Color color;

  /// A dot's side, and how high they run.
  static const side = KSpace.s4;

  @override
  State<RunningDots> createState() => _RunningDotsState();
}

class _RunningDotsState extends State<RunningDots> with SingleTickerProviderStateMixin {
  late final _running = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _running.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return SizedBox(
      height: RunningDots.side,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _running,
        builder: (context, _) => CustomPaint(painter: _Dots(_running.value, rtl: rtl, still: still, color: widget.color)),
      ),
    );
  }
}

/// Five dots that run in from the start, gather slowly in the middle and
/// run out at the end, one after another: Metro's.
class _Dots extends CustomPainter {
  _Dots(this.t, {required this.rtl, required this.still, required this.color});

  final double t;
  final bool rtl;
  final bool still;
  final Color color;

  static const count = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.height;
    final paint = Paint()..color = color;
    if (still) {
      // At rest in the middle, breathing.
      final alpha = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * 2 * math.pi));
      paint.color = color.withValues(alpha: color.a * alpha);
      for (var i = 0; i < count; i++) {
        canvas.drawRect(Rect.fromLTWH(size.width / 2 + (i - count / 2) * side * 2, 0, side, side), paint);
      }
      return;
    }
    for (var i = 0; i < count; i++) {
      // Each a little behind the one before.
      final local = (t * 1.6 - i * 0.07);
      if (local < 0 || local > 1) continue;
      // Fast, slow through the middle, fast again.
      final x = 0.5 + (local - 0.5) * (local - 0.5) * (local - 0.5) * 4 + (local - 0.5) * 0.3;
      final along = x.clamp(0.0, 1.0) * (size.width - side);
      canvas.drawRect(Rect.fromLTWH(rtl ? size.width - side - along : along, 0, side, side), paint);
    }
  }

  @override
  bool shouldRepaint(_Dots old) => old.t != t || old.rtl != rtl || old.still != still || old.color != color;
}

/// A button's [content] while what its press started runs: kept for its
/// size, hidden, with dots running across it in [ink].
Widget busyOver(Widget content, Color ink) => Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, child: content),
          Positioned(left: 0, right: 0, child: RunningDots(color: ink)),
        ],
      );
