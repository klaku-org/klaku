import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// A box to tick: square, its edge the control edge, filled with the accent
/// and ticked when [value]. With a [label], the words press it too.
class KCheckbox extends StatelessWidget {
  const KCheckbox({required this.value, required this.onChanged, this.label, this.semanticLabel, this.focusNode, super.key});

  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;

  final String? label;

  /// What a screen reader says, where there is no [label].
  final String? semanticLabel;

  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density.iconSize;
    final onChanged = this.onChanged;
    return KPressable(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      focusNode: focusNode,
      semanticsButton: false,
      semanticsChecked: value,
      semanticLabel: label ?? semanticLabel,
      builder: (context, states) => Opacity(
        opacity: states.isDisabled ? 0.4 : 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            KSurface.part(
              states: states,
              color: value ? colors.accent : colors.background,
              ink: value ? colors.onAccent : colors.ink,
              // Ticked, it is the accent, and no wash shows on it.
              fillFor: value ? (_) => colors.accent : null,
              border: value ? null : Border.all(color: colors.ruleStrong, width: KStroke.control),
              width: side,
              height: side,
              fadeWhenDisabled: false,
              child: value ? Icon(KIcons.check, size: side - KSpace.s4) : const SizedBox.shrink(),
            ),
            if (label case final label?) ...[
              const SizedBox(width: KSpace.s8),
              Text(label, style: theme.typography.label.copyWith(fontWeight: FontWeight.w400, color: colors.ink)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A switch, after Metro's: a squared track with a square thumb that slides
/// over when on, and fills with the accent.
class KSwitch extends StatelessWidget {
  const KSwitch({required this.value, required this.onChanged, this.semanticLabel, this.focusNode, super.key});

  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;

  final String? semanticLabel;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final compact = theme.density == KDensity.compact;
    // The track is a control's height less its padding, and twice as wide
    // less a little; the thumb sits a baseline in from its ends.
    final height = compact ? KSpace.s20 : KSpace.s24;
    final width = height * 2 - KSpace.s4;
    const inset = KSpace.s4;
    final thumb = height - inset * 2;
    final onChanged = this.onChanged;
    final motion = KMotion.of(context);
    return KSurface(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      focusNode: focusNode,
      semanticsButton: false,
      semanticsToggled: value,
      semanticLabel: semanticLabel,
      color: value ? colors.accent : null,
      ink: value ? colors.onAccent : colors.ink,
      border: value ? null : Border.all(color: colors.ruleStrong, width: KStroke.control),
      width: width,
      height: height,
      child: AnimatedAlign(
        duration: motion.standard,
        curve: KMotion.enter,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          // Off, the edge takes some of the inset.
          padding: EdgeInsets.all(value ? inset : inset - KStroke.control),
          child: Container(
            width: thumb,
            height: thumb,
            decoration: BoxDecoration(
              color: value ? colors.onAccent : colors.inkMuted,
              // Inside the track, its corner is the track's less the inset, so
              // the two curves keep one distance apart.
              borderRadius: BorderRadius.all(Radius.circular(KRadius.control.x - inset)),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [KSegmented].
@immutable
class KSegment<T> {
  const KSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// One of a few choices, side by side in one outlined control; the chosen one
/// filled with the accent.
class KSegmented<T> extends StatelessWidget {
  const KSegmented({required this.segments, required this.selected, required this.onChanged, super.key});

  final List<KSegment<T>> segments;
  final T selected;

  /// Null disables it.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final onChanged = this.onChanged;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: colors.ruleStrong),
          borderRadius: const BorderRadius.all(KRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(KStroke.hairline),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Each gives way where they do not all fit, its label cut short.
              for (final segment in segments)
                Flexible(
                  child: KSurface(
                    onPressed: onChanged == null ? null : () => onChanged(segment.value),
                    selected: segment.value == selected,
                    // The control is a control's height already; a taller hit area
                    // would push its segments out of its edge.
                    enlargeHitArea: false,
                    selectedColor: colors.accent,
                    inkFor: (states) => states.isSelected ? colors.onAccent : colors.ink,
                    // Inside the outline, its corner is the outline's less its width.
                    borderRadius: BorderRadius.all(Radius.circular(KRadius.control.x - KStroke.hairline)),
                    height: theme.density.controlHeight - KStroke.hairline * 2,
                    padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
                    // As wide as its label, not the room it is given.
                    child: Center(
                      widthFactor: 1,
                      child: Text(segment.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.typography.label),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of colours to choose one of, the chosen one ticked and ringed:
/// [values] drawn by [colorOf], named by [labelOf] for a screen reader.
class KSwatchPicker<T> extends StatelessWidget {
  const KSwatchPicker({
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.colorOf,
    required this.labelOf,
    this.checkColorOf,
    super.key,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelected;
  final Color Function(T value) colorOf;
  final String Function(T value) labelOf;

  /// The tick's colour on a value, to read on it; the ink by default.
  final Color Function(T value)? checkColorOf;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density == KDensity.compact ? KSpace.s24 : KSpace.s32;
    return Wrap(
      spacing: KSpace.s8,
      runSpacing: KSpace.s8,
      children: [
        for (final value in values)
          KSurface(
            onPressed: () => onSelected(value),
            selected: value == selected,
            semanticLabel: labelOf(value),
            color: colorOf(value),
            ink: checkColorOf?.call(value) ?? colors.ink,
            // Chosen, it keeps its colour: the ring and tick say so.
            selectedColor: colorOf(value),
            width: side,
            height: side,
            decoration: (fill, states) => BoxDecoration(
              color: fill,
              borderRadius: const BorderRadius.all(KRadius.control),
              border: Border.all(color: colors.ink.withValues(alpha: 0.12)),
              boxShadow: [
                // A ring of ink, then a gap of background inside it.
                if (states.isSelected) ...[
                  BoxShadow(color: colors.ink, spreadRadius: KSpace.s2 + KStroke.control),
                  BoxShadow(color: colors.background, spreadRadius: KSpace.s2),
                ],
              ],
            ),
            child: value == selected ? Icon(KIcons.check, size: side * 0.6) : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
