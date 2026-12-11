import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/number_format.dart';
import 'calculator_view_model.dart';

/// The calculator's one screen: a display over the keypad, as Apple's
/// calculators have it, everything in it set to the right: the tape of sums
/// done rising faintly above, the sum being written, and its answer, large.
///
/// The sum's field keeps the focus, so typing always goes to it; the keypad
/// and the tape put into it without taking the focus away, and give it back
/// to the field if it has gone. On a phone the keypad is the keyboard, and
/// the system's does not come up. On the web the field waits to be pressed,
/// or a key: a page that took the focus as it loaded would pull the page
/// it is in to it.
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final CalculatorViewModel viewModel;

  /// The window the page fills. Frameless, the page draws its frame: the
  /// header moves and closes it, and its edges resize it.
  final AppWindow window;

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _field = FocusNode();

  CalculatorViewModel get _vm => widget.viewModel;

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

  void _copy() {
    if (_vm.copyText case final text?) Clipboard.setData(ClipboardData(text: text));
  }


  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    return ResizeFrame(
      enabled: frameless,
      onResize: window.beginResize,
      child: KPage(
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // No title: the window has one name, the app's, and the system
              // shows it. The band holds the actions and moves the window, as
              // a note's does.
              WindowBar(
                rule: KlakuTheme.of(context).colors.rule,
                onDragStart: frameless ? window.beginMove : null,
                children: [
                  const Spacer(),
                  KIconButton(icon: KIcons.copy, tooltip: 'Copy answer', semanticIdentifier: 'copy-answer', onPressed: _vm.copyText == null ? null : _copy),
                  KIconButton(icon: KIcons.trash, tooltip: 'Clear tape', semanticIdentifier: 'clear-tape', onPressed: _vm.tape.isEmpty ? null : _vm.clearTape),
                  if (frameless) KIconButton(icon: KIcons.x, tooltip: 'Close', semanticIdentifier: 'close', onPressed: window.close),
                ],
              ),
              Expanded(child: _focusesSum(_Display(viewModel: _vm, focusNode: _field))),
              _focusesSum(_Keypad(viewModel: _vm)),
            ],
          ),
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
  const _Display({required this.viewModel, required this.focusNode});

  final CalculatorViewModel viewModel;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final gutter = KLayoutGrid.of(context).margin;
    final phone = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      _ => false,
    };

    final Widget answer;
    if (viewModel.error case final error?) {
      answer = Text(error.message, style: typography.title.copyWith(color: colors.dangerInk));
    } else {
      final value = viewModel.answer;
      answer = Text(
        value == null ? '0' : formatNumber(value),
        maxLines: 1,
        style: typography.display.copyWith(
          color: value == null || viewModel.settled ? colors.ink : colors.inkMuted,
          fontFeatures: _figures,
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {const CharacterActivator('='): viewModel.equals, const SingleActivator(LogicalKeyboardKey.escape): viewModel.clear},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _Tape(entries: viewModel.tape, onReuse: viewModel.reuse)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: KTextField(
              controller: viewModel.input,
              focusNode: focusNode,
              variant: KTextFieldVariant.bare,
              autofocus: !kIsWeb,
              textAlign: TextAlign.end,
              semanticLabel: 'Sum',
              semanticIdentifier: 'sum',
              style: typography.title.copyWith(color: colors.inkMuted, fontFeatures: _figures),
              inputFormatters: [viewModel.formatter],
              // The keypad is the keyboard on a phone.
              keyboardType: phone ? TextInputType.none : TextInputType.text,
              onSubmitted: (_) => viewModel.equals(),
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
        TextSpan(children: [
          TextSpan(text: '${entry.sum} = '),
          TextSpan(text: answer, style: TextStyle(color: colors.ink)),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}
/// The keys, as tiles set close: digits on the sunken surface, the other
/// functions on the canvas, operations tinted with the accent and equals
/// filled with it. They never take the focus; the sum's field keeps it.
class _Keypad extends StatefulWidget {
  const _Keypad({required this.viewModel});

  final CalculatorViewModel viewModel;

  @override
  State<_Keypad> createState() => _KeypadState();
}

enum _KeyKind { digit, function, operation, equals }

class _KeypadState extends State<_Keypad> {
  final _focusNodes = <String, FocusNode>{};

  FocusNode _focusFor(String label) =>
      _focusNodes[label] ??= FocusNode(canRequestFocus: false, skipTraversal: true, debugLabel: 'key $label');

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;

    KTile key(String label, VoidCallback onPressed, {_KeyKind kind = _KeyKind.function, String? name, IconData? icon, VoidCallback? onLongPress}) {
      final (Color fill, Color ink) = switch (kind) {
        _KeyKind.digit => (colors.surfaceSunken, colors.ink),
        _KeyKind.function => (colors.canvas, colors.ink),
        _KeyKind.operation => (colors.accentSubtle, colors.accentInk),
        _KeyKind.equals => (colors.accent, colors.onAccent),
      };
      return KTile(
        size: KTileSize.small,
        color: fill,
        ink: ink,
        label: name ?? label,
        semanticIdentifier: 'key.${(name ?? label).toLowerCase().replaceAll(' ', '-')}',
        focusNode: _focusFor(label),
        onPressed: onPressed,
        onLongPress: onLongPress,
        child: Center(
          child: icon != null ? Icon(icon) : Text(label, style: theme.typography.title.copyWith(color: ink, fontFeatures: _figures)),
        ),
      );
    }

    // Backspace while a sum is being written, and held, clears it; clear
    // once it is empty, for the answer left up. As iOS 18's calculator has it.
    final clearKey = vm.input.text.isEmpty
        ? key('C', vm.clear, name: 'Clear')
        : key('C', vm.backspace, name: 'Backspace', icon: KIcons.delete, onLongPress: vm.clear);
    KTile digit(String d) => key(d, () => vm.insert(d), kind: _KeyKind.digit);
    KTile op(String o, String name) => key(o, () => vm.insert(o), kind: _KeyKind.operation, name: name);

    final keyHeight = theme.density == KDensity.compact ? KSpace.s48 : KSpace.s48 + KSpace.s16;
    return Padding(
      padding: const EdgeInsets.all(KLayoutGrid.tight),
      child: KGrid(
        columns: 4,
        gap: KLayoutGrid.tight,
        rows: KGridRows.extent(keyHeight),
        children: [
          clearKey, key('( )', vm.bracket, name: 'Bracket'), key('%', () => vm.insert('%'), name: 'Percent'), op('÷', 'Divide'),
          digit('7'), digit('8'), digit('9'), op('×', 'Times'),
          digit('4'), digit('5'), digit('6'), op(minus, 'Minus'),
          digit('1'), digit('2'), digit('3'), op('+', 'Plus'),
          key('±', vm.toggleSign, name: 'Change sign'), digit('0'), key('.', () => vm.insert('.'), kind: _KeyKind.digit, name: 'Point'),
          key('=', vm.equals, kind: _KeyKind.equals, name: 'Equals'),
        ],
      ),
    );
  }
}

/// Figures of one width, so the digits of a sum and its answer line up.
const _figures = [FontFeature.tabularFigures()];
