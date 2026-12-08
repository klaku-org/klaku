import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';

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
    final side = theme.density == KDensity.compact ? 16.0 : 20.0;
    final onChanged = this.onChanged;
    return KPressable(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      focusNode: focusNode,
      semanticsButton: false,
      semanticsChecked: value,
      semanticLabel: label ?? semanticLabel,
      builder: (context, states) {
        final box = AnimatedContainer(
          duration: KMotion.of(context).fast,
          width: side,
          height: side,
          decoration: BoxDecoration(
            color: value ? colors.accent : Color.alphaBlend(colors.stateLayer(states, on: colors.ink), colors.background),
            borderRadius: const BorderRadius.all(KRadius.control),
            border: value ? null : Border.all(color: colors.ruleStrong, width: 1.5),
          ),
          child: value ? Icon(KIcons.check, size: side - 4, color: colors.onAccent) : null,
        );
        return Opacity(
          opacity: states.isDisabled ? 0.4 : 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KFocusRing(visible: states.isFocused, child: box),
              if (label case final label?) ...[
                const SizedBox(width: KSpace.s8),
                Text(
                  label,
                  style: theme.typography.label.copyWith(fontWeight: FontWeight.w400, color: colors.ink),
                ),
              ],
            ],
          ),
        );
      },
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
    final width = compact ? 36.0 : 44.0;
    final height = compact ? 18.0 : 22.0;
    final thumb = height - 8;
    final onChanged = this.onChanged;
    final motion = KMotion.of(context);
    return KPressable(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      focusNode: focusNode,
      semanticsButton: false,
      semanticsToggled: value,
      semanticLabel: semanticLabel,
      builder: (context, states) => Opacity(
        opacity: states.isDisabled ? 0.4 : 1,
        child: KFocusRing(
          visible: states.isFocused,
          child: AnimatedContainer(
            duration: motion.standard,
            curve: KMotion.enter,
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: value
                  ? Color.alphaBlend(colors.stateLayer(states, on: colors.onAccent), colors.accent)
                  : colors.stateLayer(states, on: colors.ink),
              borderRadius: const BorderRadius.all(KRadius.control),
              border: value ? null : Border.all(color: colors.ruleStrong, width: 1.5),
            ),
            child: AnimatedAlign(
              duration: motion.standard,
              curve: KMotion.enter,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.all(value ? 4 : 2.5),
                child: Container(
                  width: thumb,
                  height: thumb,
                  decoration: BoxDecoration(
                    color: value ? colors.onAccent : colors.inkMuted,
                    borderRadius: const BorderRadius.all(Radius.circular(1)),
                  ),
                ),
              ),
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
          padding: const EdgeInsets.all(1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Each gives way where they do not all fit, its label cut short.
              for (final segment in segments)
                Flexible(
                  child: KPressable(
                    onPressed: onChanged == null ? null : () => onChanged(segment.value),
                    selected: segment.value == selected,
                    // The control is a control's height already; a taller hit area
                    // would push its segments out of its edge.
                    enlargeHitArea: false,
                    builder: (context, states) {
                      final on = states.isSelected;
                      final ink = on ? colors.onAccent : colors.ink;
                      return KFocusRing(
                        visible: states.isFocused,
                        child: AnimatedContainer(
                          duration: KMotion.of(context).fast,
                          height: theme.density.controlHeight - 2,
                          padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
                          decoration: BoxDecoration(
                            color: Color.alphaBlend(colors.stateLayer(states, on: ink), on ? colors.accent : const Color(0x00000000)),
                            borderRadius: const BorderRadius.all(Radius.circular(1)),
                          ),
                          // As wide as its label, not the room it is given.
                          child: Center(
                            widthFactor: 1,
                            child: Opacity(
                              opacity: states.isDisabled ? 0.4 : 1,
                              child: Text(
                                segment.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.label.copyWith(color: ink),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
    final side = theme.density == KDensity.compact ? 22.0 : 32.0;
    return Wrap(
      spacing: KSpace.s8,
      runSpacing: KSpace.s8,
      children: [
        for (final value in values)
          KPressable(
            onPressed: () => onSelected(value),
            selected: value == selected,
            semanticLabel: labelOf(value),
            builder: (context, states) => KFocusRing(
              visible: states.isFocused,
              child: Container(
                width: side,
                height: side,
                decoration: BoxDecoration(
                  color: colorOf(value),
                  borderRadius: const BorderRadius.all(KRadius.control),
                  border: Border.all(color: colors.ink.withValues(alpha: 0.12)),
                  boxShadow: [
                    // A ring of ink, then a gap of background over it.
                    if (states.isSelected) ...[
                      BoxShadow(color: colors.ink, spreadRadius: 3.5),
                      BoxShadow(color: colors.background, spreadRadius: 2),
                    ],
                  ],
                ),
                foregroundDecoration: BoxDecoration(
                  color: colors.stateLayer(states, on: colors.ink),
                  borderRadius: const BorderRadius.all(KRadius.control),
                ),
                child: states.isSelected ? Icon(KIcons.check, size: side * 0.6, color: checkColorOf?.call(value) ?? colors.ink) : null,
              ),
            ),
          ),
      ],
    );
  }
}
