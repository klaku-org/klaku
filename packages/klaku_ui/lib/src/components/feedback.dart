import 'dart:async';

import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'running_dots.dart';

/// What something signals, which decides its color: the shared vocabulary for
/// messages, badges and counts. Never the only cue: the text says it too.
///
/// {@category Feedback}
enum KIntent {
  /// Neutral: the interface's normal ink.
  neutral,

  /// Attention: the accent.
  accent,

  /// Error or warning: the danger color.
  danger,
}

/// An inline message on the page about what's here, e.g. a folder that couldn't
/// be read, or notes changed outside the app. A bold [title], the [message]
/// below it, and an optional [action] at the end, on a band tinted with
/// [intent]'s color, with a strip of that color on the leading edge so the
/// meaning shows even where colors can't be distinguished. Screen readers
/// announce it when it appears.
///
/// {@category Feedback}
class KMessage extends StatelessWidget {
  const KMessage({
    required this.message,
    this.title,
    this.intent = KIntent.neutral,
    this.action,
    this.semanticIdentifier,
    super.key,
  });

  final String? title;
  final String message;
  final KIntent intent;

  /// A button to act on the message, e.g. `try again`.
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
          border: BorderDirectional(
            start: BorderSide(color: strip, width: KSpace.s4),
          ),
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
                    if (title case final title?)
                      Text(title, style: theme.typography.strong.copyWith(color: colors.ink)),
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

/// Shows progress: a bar filled with the accent up to [value] (0 to 1), or,
/// when progress is unknown, dots running along it ([KRunningDots]). Screen
/// readers announce [label] and the progress.
///
/// With reduced motion, the dots stay in place and pulse.
///
/// When progress is unknown, it only appears after [KMotion.waitDelay],
/// reserving its space until then, so quick loads never flash a loading state.
/// Set [delay] to false to show it immediately, for operations that obviously
/// take a while. Waiting is the default, so apps don't have to remember it.
///
/// {@category Feedback}
class KProgress extends StatefulWidget {
  const KProgress({required this.label, this.value, this.delay = true, super.key});

  /// What's in progress, e.g. `Copying notes`.
  final String label;

  /// Progress from 0 to 1, or null if unknown.
  final double? value;

  /// Whether, when progress is unknown, it waits [KMotion.waitDelay] before
  /// appearing.
  final bool delay;

  /// The bar's height, and a dot's size.
  static const thickness = KSpace.s4;

  @override
  State<KProgress> createState() => _KProgressState();
}

class _KProgressState extends State<KProgress> {
  Timer? _waiting;
  bool _waited = false;

  @override
  void initState() {
    super.initState();
    _waiting = Timer(KMotion.waitDelay, () {
      if (mounted) setState(() => _waited = true);
    });
  }

  @override
  void dispose() {
    _waiting?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final value = widget.value?.clamp(0.0, 1.0);
    // Not yet: its place held, nothing in it.
    if (value == null && widget.delay && !_waited) {
      return const SizedBox(height: KProgress.thickness, width: double.infinity);
    }
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return Semantics(
      label: widget.label,
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox(
        height: KProgress.thickness,
        width: double.infinity,
        child: value != null
            ? CustomPaint(
                painter: _Bar(value, rtl: rtl, track: colors.rule, fill: colors.accent),
              )
            : RunningDots(color: colors.accent),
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

/// What an empty screen shows: a large, light [title] (`no notes yet`), a
/// [message] explaining how to add content, and an [action] that does it.
/// Aligned to the margin like a page title, not centred, so the screen's left
/// edge is consistent whether it's empty or full.
///
/// {@category Feedback}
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

/// A small square label next to something, showing a count or a word, e.g. `3`
/// or `new`. Neutral is ink on a sunken background; accent and danger are
/// filled with their color. Screen readers read [semanticLabel] when the text
/// alone wouldn't say what it counts.
///
/// {@category Feedback}
class KBadge extends StatelessWidget {
  const KBadge(this.text, {this.intent = KIntent.neutral, this.semanticLabel, super.key});

  /// A badge showing [count], or nothing when it's zero.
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
