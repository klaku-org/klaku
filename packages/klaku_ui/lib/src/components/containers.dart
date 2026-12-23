import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import 'button.dart';

/// One button in a [KToolbar].
///
/// {@category Layout}
@immutable
class KTool {
  const KTool({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.shortcut,
    this.selected = false,
    this.semanticIdentifier,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final SingleActivator? shortcut;
  final bool selected;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// A row of icon buttons acting on one thing, like a text editor's bold and
/// italic. It's a single Tab stop with arrow keys moving between buttons
/// ([KRovingGroup]), following the WAI-ARIA toolbar pattern, so Tab skips the
/// whole toolbar in one step. [label] names it for screen readers.
///
/// {@category Layout}
class KToolbar extends StatelessWidget {
  const KToolbar({required this.tools, required this.label, this.semanticIdentifier, super.key});

  final List<KTool> tools;
  final String label;

  /// See [KPressable.semanticIdentifier]. Applies to the toolbar.
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    identifier: semanticIdentifier,
    child: KRovingGroup(
      length: tools.length,
      builder: (context, focusNodeFor) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, tool) in tools.indexed)
            KIconButton(
              icon: tool.icon,
              tooltip: tool.tooltip,
              shortcut: tool.shortcut,
              selected: tool.selected,
              focusNode: focusNodeFor(i),
              semanticIdentifier: tool.semanticIdentifier,
              onPressed: tool.onPressed,
            ),
        ],
      ),
    ),
  );
}

/// Two panes side by side, [start] and [end], with a draggable divider between
/// them. The divider moves with the pointer or, when focused, with the arrow
/// keys (one gutter per press; Home and End go to each pane's minimum). Screen
/// readers announce it as adjustable, reporting the first pane's share of the
/// width.
///
/// [fraction] is [start]'s share of the width, and [onChanged] reports it as it
/// moves, for the caller to store. Neither pane gets narrower than [minStart]
/// or [minEnd].
///
/// {@category Layout}
class KSplitView extends StatelessWidget {
  const KSplitView({
    required this.start,
    required this.end,
    required this.fraction,
    required this.onChanged,
    this.minStart = 160,
    this.minEnd = 240,
    this.label,
    this.semanticIdentifier,
    super.key,
  });

  final Widget start;
  final Widget end;
  final double fraction;
  final ValueChanged<double>? onChanged;
  final double minStart;
  final double minEnd;

  /// The divider's screen reader label. Defaults to the localized `Divider`.
  final String? label;

  /// See [KPressable.semanticIdentifier]. Applies to the divider.
  final String? semanticIdentifier;

  /// The width of the divider's pointer target. It draws a hairline.
  static const handleWidth = KSpace.s8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      // In the room the panes share: the width less the handle.
      final room = width - handleWidth;
      double clamp(double f) {
        if (room <= 0) return f;
        final least = minStart / room, most = 1 - minEnd / room;
        return least > most ? 0.5 : f.clamp(least, most);
      }

      final f = clamp(fraction);
      final first = room * f;
      return Row(
        children: [
          SizedBox(width: first, child: start),
          _Handle(
            label: label ?? KLocalizations.of(context).divider,
            semanticIdentifier: semanticIdentifier,
            fraction: f,
            onChanged: onChanged == null ? null : (to) => onChanged!(clamp(to)),
            // A gutter a press, in the room there is.
            step: width <= 0 ? 0.05 : KSpace.s16 / width,
            dragBy: (dx) => (rtl ? -dx : dx) / room,
            least: clamp(0),
            most: clamp(1),
          ),
          Expanded(child: end),
        ],
      );
    },
  );
}

class _Handle extends StatefulWidget {
  const _Handle({
    required this.label,
    required this.semanticIdentifier,
    required this.fraction,
    required this.onChanged,
    required this.step,
    required this.dragBy,
    required this.least,
    required this.most,
  });

  final String label;
  final String? semanticIdentifier;
  final double fraction;
  final ValueChanged<double>? onChanged;
  final double step;
  final double Function(double dx) dragBy;
  final double least;
  final double most;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  final _focus = FocusNode(debugLabel: 'KSplitView handle');
  bool _hovered = false;
  bool _dragging = false;

  // Where a drag began, and the fraction then: the rule follows the pointer
  // from there, not by the moves after the slop, which would leave it behind.
  double _fromX = 0;
  double _fromFraction = 0;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _to(double f) => widget.onChanged?.call(f);

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final step = widget.step;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => widget.fraction + (rtl ? -step : step),
      LogicalKeyboardKey.arrowLeft => widget.fraction - (rtl ? -step : step),
      LogicalKeyboardKey.home => widget.least,
      LogicalKeyboardKey.end => widget.most,
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    _to(to);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final enabled = widget.onChanged != null;
    final focused = _focus.hasFocus && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final lit = _hovered || _dragging || focused;
    final percent = '${(widget.fraction * 100).round()}%';
    return Semantics(
      label: widget.label,
      value: percent,
      increasedValue: '${((widget.fraction + widget.step).clamp(widget.least, widget.most) * 100).round()}%',
      decreasedValue: '${((widget.fraction - widget.step).clamp(widget.least, widget.most) * 100).round()}%',
      identifier: widget.semanticIdentifier,
      onIncrease: enabled ? () => _to(widget.fraction + widget.step) : null,
      onDecrease: enabled ? () => _to(widget.fraction - widget.step) : null,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: enabled,
        onKeyEvent: _key,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.resizeColumn : MouseCursor.defer,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onHorizontalDragStart: enabled
                ? (d) => setState(() {
                    _dragging = true;
                    _fromX = d.globalPosition.dx;
                    _fromFraction = widget.fraction;
                  })
                : null,
            onHorizontalDragUpdate: enabled
                ? (d) => _to(_fromFraction + widget.dragBy(d.globalPosition.dx - _fromX))
                : null,
            onHorizontalDragEnd: enabled ? (_) => setState(() => _dragging = false) : null,
            child: SizedBox(
              width: KSplitView.handleWidth,
              child: Center(
                // A hairline at rest; the focus colour, and thicker, when it
                // is to be moved.
                child: Container(
                  width: lit ? KStroke.focus : KStroke.hairline,
                  color: lit ? colors.focus : colors.rule,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
