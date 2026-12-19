import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import 'inputs.dart';
import 'surface.dart';

/// A box to tick: square, its edge the control edge, filled with the accent
/// and ticked when [value]. With a [label], the words press it too.
class KCheckbox extends StatelessWidget {
  const KCheckbox({
    required this.value,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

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
      semanticIdentifier: semanticIdentifier,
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
              Text(label, style: theme.typography.item.copyWith(color: colors.ink)),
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
  const KSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.focusNode,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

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
      semanticIdentifier: semanticIdentifier,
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
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Padding(
          // Off, the edge takes some of the inset.
          padding: EdgeInsets.all(value ? inset : inset - KStroke.control),
          child: Container(
            width: thumb,
            height: thumb,
            decoration: BoxDecoration(
              color: value ? colors.onAccent : colors.inkMuted,
              // Inside the track, its corner follows the track's.
              borderRadius: BorderRadius.all(KRadius.inside(KRadius.control, inset)),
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
  const KSegment({required this.value, required this.label, this.semanticIdentifier});

  final T value;
  final String label;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// One of a few choices, side by side in one outlined control; the chosen one
/// filled with the accent. The keyboard reaches it as one ([KRovingGroup]):
/// Tab to the chosen one, the arrows to choose another.
///
/// Where its segments do not all fit, it is a [KSelect] of them instead,
/// rather than cutting their labels short; give it a [label] to be heard by.
class KSegmented<T> extends StatelessWidget {
  const KSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.label,
    this.semanticIdentifier,
    super.key,
  });

  /// What it chooses, for a screen reader: `Text size`. Needed once it is
  /// a [KSelect], which a screen reader hears as one control.
  final String? label;

  /// See [KPressable.semanticIdentifier]: the group's; each segment has
  /// its own.
  final String? semanticIdentifier;

  final List<KSegment<T>> segments;
  final T selected;

  /// Null disables it.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Where its segments do not all fit, it is a menu of them, as a
      // toggle group that would otherwise cut its labels short.
      if (constraints.maxWidth < _naturalWidth(context)) {
        return KSelect<T>(
          values: [for (final s in segments) s.value],
          selected: selected,
          labelOf: (v) => segments.firstWhere((s) => s.value == v).label,
          label: label ?? '',
          semanticIdentifier: semanticIdentifier,
          onChanged: onChanged,
        );
      }
      return _segments(context);
    },
  );

  /// How wide it is with every label whole.
  double _naturalWidth(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    var width = KStroke.hairline * 2;
    for (final segment in segments) {
      final painter = TextPainter(
        text: TextSpan(text: segment.label, style: theme.typography.label),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      width += painter.width + KSpace.s12 * 2;
      painter.dispose();
    }
    return width;
  }

  Widget _segments(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final onChanged = this.onChanged;
    final chosen = segments.indexWhere((s) => s.value == selected);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: semanticIdentifier,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: colors.ruleStrong),
          borderRadius: const BorderRadius.all(KRadius.control),
        ),
        child: Padding(
          padding: const EdgeInsets.all(KStroke.hairline),
          child: KRovingGroup(
            length: segments.length,
            active: chosen < 0 ? null : chosen,
            onMove: onChanged == null ? null : (i) => onChanged(segments[i].value),
            builder: (context, focusNodeFor) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, segment) in segments.indexed)
                  Flexible(
                    child: KSurface(
                      onPressed: onChanged == null ? null : () => onChanged(segment.value),
                      focusNode: focusNodeFor(i),
                      semanticIdentifier: segment.semanticIdentifier,
                      selected: segment.value == selected,
                      // The control is a control's height already; a taller hit area
                      // would push its segments out of its edge.
                      enlargeHitArea: false,
                      selectedColor: colors.accent,
                      inkFor: (states) => states.isSelected ? colors.onAccent : colors.ink,
                      // Inside the outline, its corner follows the outline's.
                      borderRadius: BorderRadius.all(KRadius.inside(KRadius.control, KStroke.hairline)),
                      height: theme.density.controlHeight - KStroke.hairline * 2,
                      padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
                      // As wide as its label, not the room it is given.
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          segment.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.label,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of colours to choose one of, the chosen one ticked and ringed;
/// none is while [selected] is null, a colour taken from something rather
/// than chosen, as an app tile's from its icon. [values] are drawn by
/// [colorOf], named by [labelOf] for a screen reader. The keyboard reaches
/// it as one ([KRovingGroup]): Tab to the chosen one, the arrows to choose
/// another.
class KSwatchPicker<T> extends StatelessWidget {
  const KSwatchPicker({
    required this.values,
    required this.selected,
    required this.onSelected,
    required this.colorOf,
    required this.labelOf,
    this.checkColorOf,
    this.semanticIdentifier,
    this.identifierOf,
    super.key,
  });

  final List<T> values;
  final T? selected;
  final ValueChanged<T> onSelected;
  final Color Function(T value) colorOf;
  final String Function(T value) labelOf;

  /// The tick's colour on a value, to read on it; the ink by default.
  final Color Function(T value)? checkColorOf;

  /// See [KPressable.semanticIdentifier]: the picker's.
  final String? semanticIdentifier;

  /// Each value's, for a test or an agent to choose it by: `color.butter`.
  final String Function(T value)? identifierOf;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density == KDensity.compact ? KSpace.s24 : KSpace.s32;
    final selected = this.selected;
    final chosen = selected == null ? -1 : values.indexOf(selected);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: semanticIdentifier,
      child: KRovingGroup(
        length: values.length,
        active: chosen < 0 ? null : chosen,
        onMove: (i) => onSelected(values[i]),
        builder: (context, focusNodeFor) => Wrap(
          spacing: KSpace.s8,
          runSpacing: KSpace.s8,
          children: [
            for (final (i, value) in values.indexed)
              KSurface(
                onPressed: () => onSelected(value),
                focusNode: focusNodeFor(i),
                semanticIdentifier: identifierOf?.call(value),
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
                  border: Border.all(color: colors.rule),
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
        ),
      ),
    );
  }
}
