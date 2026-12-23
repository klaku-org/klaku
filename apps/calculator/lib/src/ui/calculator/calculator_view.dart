import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/number_format.dart';
import '../strings.dart';
import 'calculator_state.dart';

/// The calculator's only screen, drawn from [state] alone: a display above the
/// keypad, everything right-aligned. The tape of completed sums fades upwards
/// above the current sum, with its result shown large below it.
///
/// The sum field keeps the focus, so typing always goes into it. The keypad and
/// the tape insert into the field without taking focus, and return focus to the
/// field if it was lost. On a phone the keypad replaces the system keyboard,
/// which never appears. On the web the field waits for a click or key press
/// before taking focus, because focusing on load would scroll the embedding
/// page to it.
class CalculatorView extends StatefulWidget {
  const CalculatorView({
    required this.state,
    required this.input,
    required this.onInsert,
    required this.onBracket,
    required this.onToggleSign,
    required this.onBackspace,
    required this.onClear,
    required this.onEquals,
    required this.onReuse,
    required this.onCopy,
    required this.onClearTape,
    this.formatter,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final CalculatorState state;

  /// The sum field's controller, which keypad presses also edit.
  final TextEditingController input;

  /// Restricts typed input to characters valid in a sum.
  final TextInputFormatter? formatter;

  /// Inserts a keypad key: a digit, an operator, `%` or `.`.
  final ValueChanged<String> onInsert;
  final VoidCallback onBracket;
  final VoidCallback onToggleSign;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onEquals;
  final ValueChanged<TapeEntry> onReuse;

  /// Copies the result. Offered only while there is one.
  final VoidCallback onCopy;

  /// Clears the tape. Offered only while it has entries.
  final VoidCallback onClearTape;

  /// What a frameless window needs from the page instead of a frame: a close
  /// button, a header to drag it by, and edges to resize it from. Each is
  /// omitted when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  State<CalculatorView> createState() => _CalculatorViewState();
}

class _CalculatorViewState extends State<CalculatorView> {
  final _field = FocusNode();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// Wraps [child] so that pressing it focuses the sum field, and typing goes
  /// there next.
  Widget _focusesSum(Widget child) => Listener(
    onPointerDown: (_) {
      if (!_field.hasFocus) _field.requestFocus();
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final strings = stringsOf(context);
    final view = widget;
    final state = view.state;
    return ResizeFrame(
      enabled: view.onBeginResize != null,
      onResize: view.onBeginResize ?? (_) {},
      child: KPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // No title: the window has one name, the app's, and the system
            // shows it. The band holds the actions and moves the window, as
            // a note's does.
            WindowBar(
              onDragStart: view.onBeginMove,
              children: [
                const Spacer(),
                KIconButton(
                  icon: KIcons.copy,
                  tooltip: strings.copyAnswer,
                  semanticIdentifier: 'copy-answer',
                  onPressed: state.answer == null ? null : view.onCopy,
                ),
                KIconButton(
                  icon: KIcons.trash,
                  tooltip: strings.clearTape,
                  semanticIdentifier: 'clear-tape',
                  onPressed: state.tape.isEmpty ? null : view.onClearTape,
                ),
                if (view.onClose case final onClose?)
                  KIconButton(
                    icon: KIcons.x,
                    tooltip: KLocalizations.of(context).close,
                    semanticIdentifier: 'close',
                    onPressed: onClose,
                  ),
              ],
            ),
            Expanded(
              child: _focusesSum(_Display(view: view, focusNode: _field)),
            ),
            _focusesSum(_Keypad(view: view)),
          ],
        ),
      ),
    );
  }
}

/// Everything above the keys, as one right-aligned display: the tape, faint,
/// above the sum; the sum as typed; and its result, large. The result is muted
/// while the sum is being typed, full-strength once completed, and in the
/// danger color if there's an error. No dividers separate them, and the sum has
/// no border.
class _Display extends StatelessWidget {
  const _Display({required this.view, required this.focusNode});

  final CalculatorView view;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final strings = stringsOf(context);
    final state = view.state;
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final gutter = KLayoutGrid.of(context).margin;
    final phone = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };

    final Widget answer;
    if (state.error case final error?) {
      answer = Text(strings.invalid(error.reason.name), style: typography.title.copyWith(color: colors.dangerInk));
    } else {
      final value = state.answer;
      answer = Text(
        value == null ? '0' : formatNumber(value),
        maxLines: 1,
        style: typography.display.copyWith(
          color: value == null || state.settled ? colors.ink : colors.inkMuted,
          fontFeatures: _figures,
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {
        const CharacterActivator('='): view.onEquals,
        const SingleActivator(LogicalKeyboardKey.escape): view.onClear,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tape(entries: state.tape, onReuse: view.onReuse),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: KTextField(
              controller: view.input,
              focusNode: focusNode,
              variant: KTextFieldVariant.bare,
              autofocus: !kIsWeb,
              textAlign: TextAlign.end,
              semanticLabel: strings.sum,
              semanticIdentifier: 'sum',
              style: typography.title.copyWith(color: colors.inkMuted, fontFeatures: _figures),
              inputFormatters: [?view.formatter],
              // The keypad is the keyboard on a phone.
              keyboardType: phone ? TextInputType.none : TextInputType.text,
              onSubmitted: (_) => view.onEquals(),
              // Enter works the sum out and leaves the field focused.
              onEditingComplete: () {},
              // The keypad and the tape put into the field; pressing
              // them must leave it focused.
              onTapOutside: (_) {},
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, KSpace.s12),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              // Said as it changes, and found by the name.
              child: Semantics(
                container: true,
                liveRegion: true,
                identifier: 'answer',
                child: FittedBox(fit: BoxFit.scaleDown, child: answer),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Completed sums, faint, with the most recent closest to the current sum.
/// Pressing an entry inserts its result into the sum.
class _Tape extends StatelessWidget {
  const _Tape({required this.entries, required this.onReuse});

  final List<TapeEntry> entries;
  final ValueChanged<TapeEntry> onReuse;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.only(top: KSpace.s8),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final number = entries.length - 1 - index;
        final entry = entries[number];
        return _TapeLine(entry: entry, number: number, onPressed: () => onReuse(entry));
      },
    );
  }
}

class _TapeLine extends StatelessWidget {
  const _TapeLine({required this.entry, required this.number, required this.onPressed});

  final TapeEntry entry;

  /// The entry's position on the tape, starting at 0 for the oldest, used in
  /// its identifier: `tape.0`.
  final int number;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final answer = formatNumber(entry.value);
    final style = theme.typography.body.copyWith(color: colors.inkMuted, fontFeatures: _figures);
    return KSurface(
      onPressed: onPressed,
      enlargeHitArea: false,
      semanticLabel: stringsOf(context).tapeEntry(entry.sum, answer),
      semanticIdentifier: 'tape.$number',
      focusInset: true,
      borderRadius: BorderRadius.zero,
      constraints: BoxConstraints(minHeight: density.minHitSize),
      alignment: AlignmentDirectional.centerEnd,
      padding: EdgeInsets.symmetric(horizontal: KLayoutGrid.of(context).margin),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '${entry.sum} = '),
            TextSpan(
              text: answer,
              style: TextStyle(color: colors.ink),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

/// The keys, on the design system's keypad: digits as input keys, other
/// functions on the canvas color, operators tinted with the accent, and equals
/// filled with it. Keys never take focus; the sum field keeps it.
class _Keypad extends StatelessWidget {
  const _Keypad({required this.view});

  final CalculatorView view;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);

    final strings = stringsOf(context);

    // A key is identified by [id], the same in every language, and read out
    // by [name], or its own label.
    KKey key(
      String label,
      VoidCallback onPressed, {
      KKeyKind kind = KKeyKind.function,
      String? id,
      String? name,
      IconData? icon,
      VoidCallback? onHeld,
    }) {
      return KKey(
        label: name ?? label,
        semanticIdentifier: 'key.${id ?? label}',
        kind: kind,
        onPressed: onPressed,
        onHeld: onHeld,
        child: icon != null ? Icon(icon) : Text(label, style: theme.typography.title.copyWith(fontFeatures: _figures)),
      );
    }

    // Backspace while a sum is being written, and held, clears it; clear
    // once it is empty, for the answer left up: one key, where two would
    // crowd the keypad.
    final clearKey = view.state.sum.isEmpty
        ? key('C', view.onClear, id: 'clear', name: strings.keyClear)
        : key(
            'C',
            view.onBackspace,
            id: 'backspace',
            name: strings.keyBackspace,
            icon: KIcons.delete,
            onHeld: view.onClear,
          );
    KKey digit(String d) => key(d, () => view.onInsert(d), kind: KKeyKind.character);
    KKey op(String o, String id, String name) =>
        key(o, () => view.onInsert(o), kind: KKeyKind.tinted, id: id, name: name);

    final keyHeight = theme.density == KDensity.compact ? KSpace.s48 : KSpace.s48 + KSpace.s16;
    return Padding(
      padding: const EdgeInsets.all(KLayoutGrid.tight),
      child: KKeys(
        columns: 4,
        rowHeight: keyHeight,
        rows: [
          [
            clearKey,
            key('( )', view.onBracket, id: 'bracket', name: strings.keyBracket),
            key('%', () => view.onInsert('%'), id: 'percent', name: strings.keyPercent),
            op('÷', 'divide', strings.keyDivide),
          ],
          [digit('7'), digit('8'), digit('9'), op('×', 'times', strings.keyTimes)],
          [digit('4'), digit('5'), digit('6'), op(minus, 'minus', strings.keyMinus)],
          [digit('1'), digit('2'), digit('3'), op('+', 'plus', strings.keyPlus)],
          [
            key('±', view.onToggleSign, id: 'change-sign', name: strings.keyChangeSign),
            digit('0'),
            key('.', () => view.onInsert('.'), kind: KKeyKind.character, id: 'point', name: strings.keyPoint),
            key('=', view.onEquals, kind: KKeyKind.primary, id: 'equals', name: strings.keyEquals),
          ],
        ],
      ),
    );
  }
}

/// Fixed-width digits, so the digits of a sum and its result line up.
const _figures = [FontFeature.tabularFigures()];
