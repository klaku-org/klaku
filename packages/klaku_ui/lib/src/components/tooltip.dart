import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';

/// A short label for [child], shown after the pointer rests on it or on
/// long-press: what an icon does, plus its shortcut if it has one.
///
/// Small, square and inverse-colored, so it reads as a label rather than a
/// surface. It appears slightly below [child], centred on it, and only above it
/// when there's no room below. It lets pointer events through, so it never
/// blocks what it labels. [message] is also [child]'s screen reader label.
///
/// {@category Feedback}
class KTooltip extends StatelessWidget {
  const KTooltip({required this.message, required this.child, this.shortcut, super.key});

  final String message;

  /// A keyboard shortcut shown after [message], fainter, localized, e.g.
  /// `Ctrl+N`.
  final SingleActivator? shortcut;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = KMotion.of(context);
    return RawTooltip(
      semanticsTooltip: message,
      hoverDelay: KMotion.hoverDelay,
      animationStyle: AnimationStyle(duration: motion.fast, reverseDuration: motion.fast),
      positionDelegate: _below,
      ignorePointer: true,
      tooltipBuilder: (context, animation) => FadeTransition(
        opacity: animation,
        child: _Label(message: message, shortcut: shortcut),
      ),
      child: child,
    );
  }

  /// Positions the tooltip below [child], [gap] away from it. (Flutter's
  /// default positions it from the child's centre, overlapping it.)
  static Offset _below(TooltipPositionContext context) => positionDependentBox(
    size: context.overlaySize,
    childSize: context.tooltipSize,
    target: context.target,
    verticalOffset: context.targetSize.height / 2 + gap,
    preferBelow: true,
    margin: KSpace.s8,
  );

  /// The distance between the tooltip and what it labels.
  static const gap = KSpace.s4;
}

class _Label extends StatelessWidget {
  const _Label({required this.message, required this.shortcut});

  final String message;
  final SingleActivator? shortcut;

  // In the opposite brightness of the page, whatever it names.
  @override
  Widget build(BuildContext context) => KTone.inverse(fill: false, child: Builder(builder: _label));

  Widget _label(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final style = theme.typography.caption.copyWith(color: colors.ink);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: KSpace.s4),
      decoration: BoxDecoration(color: colors.background, borderRadius: const BorderRadius.all(KRadius.control)),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: message),
            if (shortcut case final shortcut?)
              TextSpan(
                text: '  ${KLocalizations.of(context).shortcut(shortcut)}',
                style: TextStyle(color: colors.inkMuted),
              ),
          ],
        ),
        style: style,
      ),
    );
  }
}
