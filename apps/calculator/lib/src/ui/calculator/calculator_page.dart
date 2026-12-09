import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/number_format.dart';
import 'calculator_view_model.dart';

/// The calculator's one screen: the tape of sums done, the sum being
/// written with its answer under it, and the keypad.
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
    final theme = KlakuTheme.of(context);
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
              WindowTitle(
                title: 'calculator',
                onDragStart: frameless ? window.beginMove : null,
                onClose: frameless ? window.close : null,
                actions: [
                  KIconButton(icon: KIcons.copy, tooltip: 'Copy answer', onPressed: _vm.copyText == null ? null : _copy),
                  KIconButton(icon: KIcons.trash, tooltip: 'Clear tape', onPressed: _vm.tape.isEmpty ? null : _vm.clearTape),
                ],
              ),
              const KDivider(),
              Expanded(
                child: _focusesSum(_Tape(entries: _vm.tape, onReuse: _vm.reuse)),
              ),
              const KDivider(),
              Padding(
                padding: EdgeInsets.fromLTRB(theme.density.gutter, KSpace.s12, theme.density.gutter, KSpace.s12),
                child: _SumField(viewModel: _vm, focusNode: _field),
              ),
              _focusesSum(_Keypad(viewModel: _vm)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sums done, the latest at the foot, by the sum being written. A row
/// pressed puts its answer in the sum.
class _Tape extends StatelessWidget {
  const _Tape({required this.entries, required this.onReuse});

  final List<TapeEntry> entries;
  final ValueChanged<TapeEntry> onReuse;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      reverse: true,
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[entries.length - 1 - index];
        return _TapeRow(entry: entry, divider: index > 0, onPressed: () => onReuse(entry));
      },
    );
  }
}

class _TapeRow extends StatelessWidget {
  const _TapeRow({required this.entry, required this.divider, required this.onPressed});

  final TapeEntry entry;

  /// Whether a hairline closes the row; not the last, which sits on the
  /// rule above the sum.
  final bool divider;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final answer = formatNumber(entry.value);
    return KPressable(
      onPressed: onPressed,
      enlargeHitArea: false,
      semanticLabel: '${entry.sum} = $answer',
      builder: (context, states) => KFocusRing(
        visible: states.isFocused,
        inset: true,
        radius: Radius.zero,
        child: AnimatedContainer(
          duration: KMotion.of(context).fast,
          constraints: BoxConstraints(minHeight: density.minHitSize),
          padding: EdgeInsets.symmetric(horizontal: density.gutter, vertical: density.rowPadding),
          decoration: BoxDecoration(
            color: colors.stateLayer(states, on: colors.ink),
            border: divider ? Border(bottom: BorderSide(color: colors.rule)) : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  entry.sum,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.copyWith(color: colors.inkMuted, fontFeatures: _figures),
                ),
              ),
              const SizedBox(width: KSpace.s12),
              Text(
                answer,
                style: theme.typography.strong.copyWith(color: colors.ink, fontFeatures: _figures),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sum, typed or put in by the keypad, and its answer under it: muted
/// while it is being written, in the ink once done, in danger when it has
/// none.
class _SumField extends StatelessWidget {
  const _SumField({required this.viewModel, required this.focusNode});

  final CalculatorViewModel viewModel;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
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
          color: value == null ? colors.inkFaint : (viewModel.settled ? colors.ink : colors.inkMuted),
          fontFeatures: _figures,
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {const CharacterActivator('='): viewModel.equals, const SingleActivator(LogicalKeyboardKey.escape): viewModel.clear},
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: KTextField(
                  controller: viewModel.input,
                  focusNode: focusNode,
                  variant: KTextFieldVariant.bare,
                  autofocus: !kIsWeb,
                  placeholder: 'Type a sum',
                  semanticLabel: 'Sum',
                  style: typography.title.copyWith(fontFeatures: _figures),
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
              KIconButton(icon: KIcons.delete, tooltip: 'Backspace', onPressed: viewModel.input.text.isEmpty ? null : viewModel.backspace),
            ],
          ),
          const SizedBox(height: KSpace.s4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FittedBox(fit: BoxFit.scaleDown, child: answer),
          ),
        ],
      ),
    );
  }
}

/// The keys, after a phone's: digits on the background, operations on the
/// sunken surface, equals in the accent, ruled apart. They never take the
/// focus; the sum's field keeps it.
class _Keypad extends StatefulWidget {
  const _Keypad({required this.viewModel});

  final CalculatorViewModel viewModel;

  @override
  State<_Keypad> createState() => _KeypadState();
}

enum _KeyKind { digit, operation, equals }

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
    final colors = KlakuTheme.of(context).colors;
    Widget key(String label, VoidCallback onPressed, {_KeyKind kind = _KeyKind.operation, String? name}) => Expanded(
      child: _Key(label: label, name: name ?? label, kind: kind, focusNode: _focusFor(label), onPressed: onPressed),
    );
    Widget digit(String d) => key(d, () => vm.insert(d), kind: _KeyKind.digit);
    Widget op(String o, String name) => key(o, () => vm.insert(o), name: name);
    Widget row(List<Widget> keys) => Expanded(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 1, children: keys),
    );

    final density = KlakuTheme.of(context).density;
    return Container(
      color: colors.rule,
      padding: const EdgeInsets.only(top: 1),
      height: (density == KDensity.compact ? KSpace.s48 : KSpace.s48 + KSpace.s16) * 5 + 5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 1,
        children: [
          row([key('C', vm.clear, name: 'Clear'), key('( )', vm.bracket, name: 'Bracket'), op('%', 'Percent'), op('÷', 'Divide')]),
          row([digit('7'), digit('8'), digit('9'), op('×', 'Times')]),
          row([digit('4'), digit('5'), digit('6'), op(minus, 'Minus')]),
          row([digit('1'), digit('2'), digit('3'), op('+', 'Plus')]),
          row([
            key('±', vm.toggleSign, name: 'Change sign'),
            digit('0'),
            key('.', () => vm.insert('.'), kind: _KeyKind.digit, name: 'Point'),
            key('=', vm.equals, kind: _KeyKind.equals, name: 'Equals'),
          ]),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.name, required this.kind, required this.focusNode, required this.onPressed});

  final String label;

  /// What a screen reader says for it.
  final String name;

  final _KeyKind kind;
  final FocusNode focusNode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final (Color fill, Color ink) = switch (kind) {
      _KeyKind.digit => (colors.background, colors.ink),
      _KeyKind.operation => (colors.surfaceSunken, colors.ink),
      _KeyKind.equals => (colors.accent, colors.onAccent),
    };
    return KPressable(
      onPressed: onPressed,
      focusNode: focusNode,
      enlargeHitArea: false,
      semanticLabel: name,
      builder: (context, states) => AnimatedContainer(
        duration: KMotion.of(context).fast,
        alignment: Alignment.center,
        color: Color.alphaBlend(colors.stateLayer(states, on: ink), fill),
        child: Text(
          label,
          style: theme.typography.title.copyWith(color: ink, fontFeatures: _figures),
        ),
      ),
    );
  }
}

/// Figures of one width, so the digits of a sum and its answer line up.
const _figures = [FontFeature.tabularFigures()];
