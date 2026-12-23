import 'package:flutter/widgets.dart';

import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import 'inputs.dart';
import 'surface.dart';

/// A checkbox: square, with a control border, filled with the accent and
/// checked when [value]. With a [label], pressing the label toggles it too.
///
/// {@category Buttons and inputs}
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

  /// Called with the new value; null disables the checkbox.
  final ValueChanged<bool>? onChanged;

  final String? label;

  /// The screen reader label, when there's no [label].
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

/// A switch: a square track with a square thumb that slides across when on,
/// filling the track with the accent.
///
/// {@category Buttons and inputs}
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

  /// Called with the new value; null disables the switch.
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

/// One option in a [KSegmented].
///
/// {@category Buttons and inputs}
@immutable
class KSegment<T> {
  const KSegment({required this.value, required this.label, this.semanticIdentifier});

  final T value;
  final String label;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// A choice between a few options, side by side in one outlined control, with
/// the selected one filled with the accent. Keyboard users reach it as a single
/// control ([KRovingGroup]): Tab focuses the selected option, and arrow keys
/// select another.
///
/// If its segments don't all fit, it becomes a [KSelect] of them instead of
/// truncating their labels; give it a [label] for screen readers in that case.
///
/// {@category Buttons and inputs}
class KSegmented<T> extends StatelessWidget {
  const KSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.label,
    this.semanticIdentifier,
    super.key,
  });

  /// What it selects, for screen readers, e.g. `Text size`. Required once it
  /// becomes a [KSelect], which screen readers announce as one control.
  final String? label;

  /// See [KPressable.semanticIdentifier]. Applies to the group; each segment
  /// has its own.
  final String? semanticIdentifier;

  final List<KSegment<T>> segments;
  final T selected;

  /// Called with the newly selected value; null disables the control.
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

  /// Its width with every label shown in full.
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

/// A row of colors to choose from, with the selected one checked and ringed.
/// None is selected while [selected] is null, e.g. for a color derived from
/// something rather than chosen, like an app tile's from its icon. [values] are
/// drawn with [colorOf] and labelled with [labelOf] for screen readers.
/// Keyboard users reach it as a single control ([KRovingGroup]): Tab focuses
/// the selected color, and arrow keys select another.
///
/// {@category Buttons and inputs}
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

  /// The checkmark color on each value, so it's legible on it. Defaults to the
  /// ink.
  final Color Function(T value)? checkColorOf;

  /// See [KPressable.semanticIdentifier]. Applies to the picker.
  final String? semanticIdentifier;

  /// Each value's identifier, for tests and agents to select it by, e.g.
  /// `color.butter`.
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
