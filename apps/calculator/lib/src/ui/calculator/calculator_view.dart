import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/number_format.dart';
import 'calculator_state.dart';

/// The calculator's one screen, drawn from [state] alone: a display over
/// the keypad, as Apple's calculators have it, everything in it set to the
/// right: the tape of sums done rising faintly above, the sum being
/// written, and its answer, large.
///
/// The sum's field keeps the focus, so typing always goes to it; the keypad
/// and the tape put into it without taking the focus away, and give it back
/// to the field if it has gone. On a phone the keypad is the keyboard, and
/// the system's does not come up. On the web the field waits to be pressed,
/// or a key: a page that took the focus as it loaded would pull the page
/// it is in to it.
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

  /// The sum's field, which the keypad's presses edit too.
  final TextEditingController input;

  /// Keeps what is typed to a sum's characters.
  final TextInputFormatter? formatter;

  /// A key put in as the keypad has it: a digit, an operator, `%`, `.`.
  final ValueChanged<String> onInsert;
  final VoidCallback onBracket;
  final VoidCallback onToggleSign;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onEquals;
  final ValueChanged<TapeEntry> onReuse;

  /// Copies the answer, offered while there is one.
  final VoidCallback onCopy;

  /// Clears the tape, offered while it has sums.
  final VoidCallback onClearTape;

  /// What a frameless window needs from the page in place of a frame: a
  /// close button, a header to move it by, and edges to resize it from.
  /// Each is left out when null.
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

  /// [child], a press on which focuses the sum, so typing goes there next.
  Widget _focusesSum(Widget child) => Listener(
    onPointerDown: (_) {
      if (!_field.hasFocus) _field.requestFocus();
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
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
                  tooltip: 'Copy answer',
                  semanticIdentifier: 'copy-answer',
                  onPressed: state.answer == null ? null : view.onCopy,
                ),
                KIconButton(
                  icon: KIcons.trash,
                  tooltip: 'Clear tape',
                  semanticIdentifier: 'clear-tape',
                  onPressed: state.tape.isEmpty ? null : view.onClearTape,
                ),
                if (view.onClose case final onClose?)
                  KIconButton(icon: KIcons.x, tooltip: 'Close', semanticIdentifier: 'close', onPressed: onClose),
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

/// Everything above the keys, as one display set to the right: the tape,
/// faint, rising from the sum; the sum as it is written; and its answer,
/// large: muted while the sum is being written, in the ink once done, in
/// danger when it has none. No rules part them, and the sum has no box.
class _Display extends StatelessWidget {
  const _Display({required this.view, required this.focusNode});

  final CalculatorView view;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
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
      answer = Text(error.message, style: typography.title.copyWith(color: colors.dangerInk));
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
              semanticLabel: 'Sum',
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

/// The sums done, faint, the latest nearest the sum being written. A line
/// pressed puts its answer in the sum.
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

  /// Where it is on the tape, the first sum done 0: `tape.0`.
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
      semanticLabel: '${entry.sum} = $answer',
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

/// The keys, on the design system's keypad: digits as what is typed, the
/// other functions on the canvas, operations tinted with the accent and
/// equals filled with it. They never take the focus; the sum's field keeps
/// it.
class _Keypad extends StatelessWidget {
  const _Keypad({required this.view});

  final CalculatorView view;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);

    KKey key(
      String label,
      VoidCallback onPressed, {
      KKeyKind kind = KKeyKind.function,
      String? name,
      IconData? icon,
      VoidCallback? onHeld,
    }) {
      return KKey(
        label: name ?? label,
        semanticIdentifier: 'key.${(name ?? label).toLowerCase().replaceAll(' ', '-')}',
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
        ? key('C', view.onClear, name: 'Clear')
        : key('C', view.onBackspace, name: 'Backspace', icon: KIcons.delete, onHeld: view.onClear);
    KKey digit(String d) => key(d, () => view.onInsert(d), kind: KKeyKind.character);
    KKey op(String o, String name) => key(o, () => view.onInsert(o), kind: KKeyKind.tinted, name: name);

    final keyHeight = theme.density == KDensity.compact ? KSpace.s48 : KSpace.s48 + KSpace.s16;
    return Padding(
      padding: const EdgeInsets.all(KLayoutGrid.tight),
      child: KKeys(
        columns: 4,
        rowHeight: keyHeight,
        rows: [
          [
            clearKey,
            key('( )', view.onBracket, name: 'Bracket'),
            key('%', () => view.onInsert('%'), name: 'Percent'),
            op('÷', 'Divide'),
          ],
          [digit('7'), digit('8'), digit('9'), op('×', 'Times')],
          [digit('4'), digit('5'), digit('6'), op(minus, 'Minus')],
          [digit('1'), digit('2'), digit('3'), op('+', 'Plus')],
          [
            key('±', view.onToggleSign, name: 'Change sign'),
            digit('0'),
            key('.', () => view.onInsert('.'), kind: KKeyKind.character, name: 'Point'),
            key('=', view.onEquals, kind: KKeyKind.primary, name: 'Equals'),
          ],
        ],
      ),
    );
  }
}

/// Figures of one width, so the digits of a sum and its answer line up.
const _figures = [FontFeature.tabularFigures()];
