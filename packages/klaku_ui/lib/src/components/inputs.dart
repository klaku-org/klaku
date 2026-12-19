import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import 'button.dart';
import 'menu.dart';
import 'surface.dart';
import 'text_field.dart';

/// One choice of a [KRadioGroup].
@immutable
class KRadio<T> {
  const KRadio({required this.value, required this.label, this.semanticIdentifier});

  final T value;
  final String label;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// One of a few choices, each on its own line with its words, for when the
/// choices need words to say what they are; [KSegmented] where a word each
/// will do. The keyboard reaches it as one ([KRovingGroup]): Tab to the
/// chosen one, the arrows to choose another.
///
/// Its mark is round, as Metro's was, where everything else is square: a
/// square one would read as a checkbox, which allows any number.
class KRadioGroup<T> extends StatelessWidget {
  const KRadioGroup({
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.semanticIdentifier,
    super.key,
  });

  final List<KRadio<T>> choices;
  final T? selected;

  /// Null disables it.
  final ValueChanged<T>? onChanged;

  /// See [KPressable.semanticIdentifier]: the group's; each choice has its
  /// own.
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final side = theme.density.iconSize;
    final onChanged = this.onChanged;
    final chosen = choices.indexWhere((c) => c.value == selected);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      identifier: semanticIdentifier,
      child: KRovingGroup(
        length: choices.length,
        active: chosen < 0 ? null : chosen,
        onMove: onChanged == null ? null : (i) => onChanged(choices[i].value),
        builder: (context, focusNodeFor) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, choice) in choices.indexed)
              KPressable(
                onPressed: onChanged == null ? null : () => onChanged(choice.value),
                focusNode: focusNodeFor(i),
                semanticsButton: false,
                semanticsChecked: i == chosen,
                semanticsInGroup: true,
                semanticLabel: choice.label,
                semanticIdentifier: choice.semanticIdentifier,
                builder: (context, states) => Opacity(
                  opacity: states.isDisabled ? 0.4 : 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: KSpace.s4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KFocusRing(
                          visible: states.isFocused,
                          radius: Radius.circular(side / 2),
                          child: Container(
                            width: side,
                            height: side,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color.alphaBlend(colors.stateLayer(states, on: colors.ink), colors.background),
                              border: Border.all(
                                color: i == chosen ? colors.accent : colors.ruleStrong,
                                width: KStroke.control,
                              ),
                            ),
                            child: i == chosen
                                ? Container(
                                    width: side / 2,
                                    height: side / 2,
                                    decoration: BoxDecoration(shape: BoxShape.circle, color: colors.accent),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: KSpace.s8),
                        Text(choice.label, style: theme.typography.item.copyWith(color: colors.ink)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A value along a range, [min] to [max], moved by a finger or a pointer
/// along its track, or by the keys: the arrows a [step], Page Up and Down a
/// tenth, Home and End to its ends. Its track is the rule, filled with the
/// accent to a thumb that is a short bar, square as everything is, as
/// Metro's was. A screen reader hears [label] and [valueLabel], and moves
/// it a step at a time. Right to left, it runs the other way.
class KSlider extends StatefulWidget {
  const KSlider({
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0,
    this.max = 1,
    this.step,
    this.valueLabel,
    this.semanticIdentifier,
    super.key,
  });

  final double value;

  /// Null disables it.
  final ValueChanged<double>? onChanged;

  final double min;
  final double max;

  /// What a key or a screen reader moves it by, and what it settles on;
  /// a hundredth of the range when null, and anywhere between.
  final double? step;

  /// What it is: `Text size`.
  final String label;

  /// How the value is said: `120%`. The value itself when null.
  final String Function(double value)? valueLabel;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  @override
  State<KSlider> createState() => _KSliderState();
}

class _KSliderState extends State<KSlider> {
  final _focus = FocusNode(debugLabel: 'KSlider');
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    FocusManager.instance.addHighlightModeListener(_highlight);
  }

  void _highlight(FocusHighlightMode _) {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_highlight);
    _focus.dispose();
    super.dispose();
  }

  double get _step => widget.step ?? (widget.max - widget.min) / 100;

  double _settle(double v) {
    final clamped = v.clamp(widget.min, widget.max);
    if (widget.step == null) return clamped;
    final steps = ((clamped - widget.min) / widget.step!).round();
    return (widget.min + steps * widget.step!).clamp(widget.min, widget.max);
  }

  void _set(double v) {
    final settled = _settle(v);
    if (settled != widget.value) widget.onChanged?.call(settled);
  }

  String _say(double v) =>
      widget.valueLabel?.call(v) ??
      (widget.step != null && widget.step! >= 1 ? v.round().toString() : v.toStringAsFixed(2));

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final page = (widget.max - widget.min) / 10;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => widget.value + (rtl ? -_step : _step),
      LogicalKeyboardKey.arrowLeft => widget.value - (rtl ? -_step : _step),
      LogicalKeyboardKey.arrowUp => widget.value + _step,
      LogicalKeyboardKey.arrowDown => widget.value - _step,
      LogicalKeyboardKey.pageUp => widget.value + page,
      LogicalKeyboardKey.pageDown => widget.value - page,
      LogicalKeyboardKey.home => widget.min,
      LogicalKeyboardKey.end => widget.max,
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    _set(to);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final enabled = widget.onChanged != null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final span = widget.max - widget.min;
    final t = span == 0 ? 0.0 : ((widget.value - widget.min) / span).clamp(0.0, 1.0);
    // A finger's height under a finger, a control's under a pointer.
    final height = math.max(theme.density.minHitSize, theme.density.controlHeight);
    final focused = _focus.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    const thumbWidth = KSpace.s8;

    void at(Offset local, double width) {
      final along = ((local.dx - thumbWidth / 2) / (width - thumbWidth)).clamp(0.0, 1.0);
      _set(widget.min + (rtl ? 1 - along : along) * span);
    }

    return Semantics(
      slider: true,
      label: widget.label,
      value: _say(widget.value),
      increasedValue: _say(_settle(widget.value + _step)),
      decreasedValue: _say(_settle(widget.value - _step)),
      enabled: enabled,
      identifier: widget.semanticIdentifier,
      onIncrease: enabled ? () => _set(widget.value + _step) : null,
      onDecrease: enabled ? () => _set(widget.value - _step) : null,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: enabled,
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final x = (rtl ? 1 - t : t) * (width - thumbWidth);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapDown: enabled ? (d) => at(d.localPosition, width) : null,
                onHorizontalDragStart: enabled ? (d) => at(d.localPosition, width) : null,
                onHorizontalDragUpdate: enabled ? (d) => at(d.localPosition, width) : null,
                child: Opacity(
                  opacity: enabled ? 1 : 0.4,
                  child: SizedBox(
                    height: height,
                    width: width,
                    child: Stack(
                      children: [
                        Positioned(
                          left: thumbWidth / 2,
                          right: thumbWidth / 2,
                          top: (height - KSpace.s4) / 2,
                          height: KSpace.s4,
                          child: ColoredBox(color: colors.rule),
                        ),
                        Positioned(
                          left: rtl ? x + thumbWidth / 2 : thumbWidth / 2,
                          width: rtl ? width - x - thumbWidth : x,
                          top: (height - KSpace.s4) / 2,
                          height: KSpace.s4,
                          child: ColoredBox(color: colors.accent),
                        ),
                        Positioned(
                          left: x,
                          width: thumbWidth,
                          top: (height - KSpace.s24) / 2,
                          height: KSpace.s24,
                          child: KFocusRing(
                            visible: focused,
                            child: ColoredBox(
                              color: _hovered && enabled
                                  ? Color.alphaBlend(
                                      colors.stateLayer({WidgetState.hovered}, on: colors.background),
                                      colors.ink,
                                    )
                                  : colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// One of a few values, chosen from a menu: a control the height of a
/// field showing the [selected] one's [labelOf], with a chevron; pressed,
/// the menu of [values], the chosen one ticked. For more choices than
/// [KSegmented] has room for, and fewer than a search needs.
class KSelect<T> extends StatelessWidget {
  const KSelect({
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
    required this.label,
    this.semanticIdentifier,
    super.key,
  });

  final List<T> values;
  final T selected;

  /// Null disables it.
  final ValueChanged<T>? onChanged;

  final String Function(T value) labelOf;

  /// What it chooses, for a screen reader: `Colour of new notes`.
  final String label;

  /// See [KPressable.semanticIdentifier]; each value in its menu is this
  /// and its place, `colour.2`.
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final onChanged = this.onChanged;
    return KMenuAnchor(
      items: [
        for (final (i, value) in values.indexed)
          KMenuItem(
            label: labelOf(value),
            checked: value == selected,
            semanticIdentifier: semanticIdentifier == null ? null : '$semanticIdentifier.$i',
            onPressed: onChanged == null ? null : () => onChanged(value),
          ),
      ],
      builder: (context, menu, _) => KSurface(
        onPressed: onChanged == null ? null : () => menu.isOpen ? menu.close() : menu.open(),
        selected: menu.isOpen,
        semanticLabel: '$label, ${labelOf(selected)}',
        semanticIdentifier: semanticIdentifier,
        color: colors.background,
        border: Border.all(color: colors.ruleStrong),
        height: density.controlHeight,
        padding: const EdgeInsetsDirectional.only(start: KSpace.s12, end: KSpace.s8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                labelOf(selected),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.item.copyWith(color: colors.ink),
              ),
            ),
            const SizedBox(width: KSpace.s8),
            Icon(KIcons.chevronDown, size: density.iconSize, color: colors.inkMuted),
          ],
        ),
      ),
    );
  }
}

/// A field to search with: a magnifier before what is typed, a button to
/// clear it once there is something, and Escape clears it too. [onChanged]
/// is told as each letter is typed, to filter in place.
class KSearchField extends StatefulWidget {
  const KSearchField({
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.semanticIdentifier,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// `search`, in the app's language, when null.
  final String? placeholder;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  /// See [KPressable.semanticIdentifier]; the clear button is this and
  /// `.clear`.
  final String? semanticIdentifier;

  @override
  State<KSearchField> createState() => _KSearchFieldState();
}

class _KSearchFieldState extends State<KSearchField> {
  TextEditingController? _own;
  TextEditingController get _controller => widget.controller ?? (_own ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(KSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _own)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final density = KlakuTheme.of(context).density;
    return CallbackShortcuts(
      bindings: {if (_controller.text.isNotEmpty) const SingleActivator(LogicalKeyboardKey.escape): _clear},
      child: KTextField(
        controller: _controller,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        placeholder: widget.placeholder ?? KLocalizations.of(context).search,
        semanticIdentifier: widget.semanticIdentifier,
        textInputAction: TextInputAction.search,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        leading: Icon(KIcons.search, size: density.iconSize),
        trailing: _controller.text.isEmpty
            ? null
            : KIconButton(
                icon: KIcons.x,
                tooltip: KLocalizations.of(context).clear,
                semanticIdentifier: widget.semanticIdentifier == null ? null : '${widget.semanticIdentifier}.clear',
                onPressed: _clear,
              ),
      ),
    );
  }
}

/// Words that go somewhere, in a line of others: in the accent's ink,
/// underlined, heard as a link. Pressed, [onPressed] goes.
class KLink extends StatelessWidget {
  const KLink(this.label, {required this.onPressed, this.semanticIdentifier, super.key});

  final String label;
  final VoidCallback? onPressed;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    return KPressable(
      onPressed: onPressed,
      semanticsButton: false,
      semanticsLink: true,
      semanticIdentifier: semanticIdentifier,
      enlargeHitArea: false,
      builder: (context, states) => KFocusRing(
        visible: states.isFocused,
        child: Text(
          label,
          style: DefaultTextStyle.of(context).style.copyWith(
            color: colors.accentInk,
            decoration: TextDecoration.underline,
            decorationColor: states.contains(WidgetState.hovered) ? colors.accentInk : colors.ruleStrong,
            decorationThickness: states.contains(WidgetState.hovered) ? 2 : 1,
          ),
        ),
      ),
    );
  }
}
