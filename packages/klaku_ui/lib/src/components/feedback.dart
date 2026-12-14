import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// What something is about, which sets its colour: the shared vocabulary of
/// what a message, a badge or a count means. Never the only sign of it:
/// the words say it too.
enum KIntent {
  /// Plain: the interface's own ink.
  neutral,

  /// To be noticed: the accent.
  accent,

  /// Gone wrong, or about to: danger.
  danger,
}

/// A message set into the page, about what is here: a folder that could not
/// be read, an update to the notes outside. Its [title] strong, its
/// [message] under it, an [action] at its end; a band of [intent]'s tint
/// with a strip of its colour on the leading edge, so the meaning shows
/// where colour cannot be told apart. A screen reader hears it as it
/// appears.
class KMessage extends StatelessWidget {
  const KMessage({required this.message, this.title, this.intent = KIntent.neutral, this.action, this.semanticIdentifier, super.key});

  final String? title;
  final String message;
  final KIntent intent;

  /// A button that does something about it: `try again`.
  final Widget? action;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final (fill, strip) = switch (intent) {
      KIntent.neutral => (colors.surfaceSunken, colors.ruleStrong),
      KIntent.accent => (colors.accentSubtle, colors.accentInk),
      KIntent.danger => (colors.dangerSubtle, colors.dangerInk),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      identifier: semanticIdentifier,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          border: BorderDirectional(start: BorderSide(color: strip, width: KSpace.s4)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(KSpace.s12, KSpace.s12, KSpace.s12, KSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title case final title?) Text(title, style: theme.typography.strong.copyWith(color: colors.ink)),
                    Text(message, style: theme.typography.bodySmall.copyWith(color: colors.ink)),
                  ],
                ),
              ),
              if (action case final action?) ...[const SizedBox(width: KSpace.s12), action],
            ],
          ),
        ),
      ),
    );
  }
}

/// How far along something is: a bar filled with the accent to [value],
/// from 0 to 1; or, where it is not known, dots running along it, as
/// Metro's did. A screen reader hears [label] and how far.
///
/// With reduced motion the dots stand still and pulse in place.
class KProgress extends StatefulWidget {
  const KProgress({required this.label, this.value, super.key});

  /// What is under way: `Copying notes`.
  final String label;

  /// From 0 to 1; null when not known.
  final double? value;

  /// The bar's height, and a dot's side.
  static const thickness = KSpace.s4;

  @override
  State<KProgress> createState() => _KProgressState();
}

class _KProgressState extends State<KProgress> with SingleTickerProviderStateMixin {
  late final _running = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(KProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.value == null) {
      if (!_running.isAnimating) _running.repeat();
    } else {
      _running.stop();
    }
  }

  @override
  void dispose() {
    _running.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final value = widget.value?.clamp(0.0, 1.0);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return Semantics(
      label: widget.label,
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox(
        height: KProgress.thickness,
        width: double.infinity,
        child: value != null
            ? CustomPaint(painter: _Bar(value, rtl: rtl, track: colors.rule, fill: colors.accent))
            : AnimatedBuilder(
                animation: _running,
                builder: (context, _) => CustomPaint(painter: _Dots(_running.value, rtl: rtl, still: still, color: colors.accent)),
              ),
      ),
    );
  }
}

class _Bar extends CustomPainter {
  _Bar(this.value, {required this.rtl, required this.track, required this.fill});

  final double value;
  final bool rtl;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = track);
    final width = size.width * value;
    final start = rtl ? size.width - width : 0.0;
    canvas.drawRect(Rect.fromLTWH(start, 0, width, size.height), Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_Bar old) => old.value != value || old.rtl != rtl || old.track != track || old.fill != fill;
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

/// What a screen with nothing on it says: a large, light [title] (`no notes
/// yet`), a [message] that says how to fill it, and the [action] that
/// does. Set on the margin, as a page's title is, not in the middle: the
/// screen keeps its left edge empty or full.
class KEmpty extends StatelessWidget {
  const KEmpty({required this.title, this.message, this.action, super.key});

  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final margin = KLayoutGrid.of(context).margin;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin, vertical: KSpace.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: theme.typography.title.copyWith(color: colors.inkMuted)),
          if (message case final message?) ...[
            const SizedBox(height: KSpace.s8),
            Text(message, style: theme.typography.body.copyWith(color: colors.inkMuted)),
          ],
          if (action case final action?) ...[const SizedBox(height: KSpace.s16), action],
        ],
      ),
    );
  }
}

/// A count or a word beside something: `3`, `new`. Square, small, of
/// [intent]: neutral is the ink on a sunken patch, accent and danger their
/// fill. A screen reader hears [semanticLabel] where the text alone would
/// not say what it counts.
class KBadge extends StatelessWidget {
  const KBadge(this.text, {this.intent = KIntent.neutral, this.semanticLabel, super.key});

  /// A count of [count] things, nothing when none.
  static Widget count(int count, {KIntent intent = KIntent.accent, String? semanticLabel}) =>
      count <= 0 ? const SizedBox.shrink() : KBadge('$count', intent: intent, semanticLabel: semanticLabel);

  final String text;
  final KIntent intent;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final (fill, ink) = switch (intent) {
      KIntent.neutral => (colors.surfaceSunken, colors.ink),
      KIntent.accent => (colors.accent, colors.onAccent),
      KIntent.danger => (colors.danger, colors.onDanger),
    };
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Container(
        constraints: const BoxConstraints(minWidth: KSpace.s20),
        height: KSpace.s20,
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s4 + KSpace.s2),
        alignment: Alignment.center,
        color: fill,
        child: Text(text, maxLines: 1, style: theme.typography.micro.copyWith(color: ink, height: 1)),
      ),
    );
  }
}
