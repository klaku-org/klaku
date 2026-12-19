import 'package:flutter/widgets.dart';
import 'package:klaku_calculator/views.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// Klaku Calculator's screen: empty, with a sum being typed, with completed
/// sums on the tape, and with an invalid sum.
final calculator = WidgetbookFolder(
  name: 'Calculator',
  children: [
    WidgetbookComponent(
      name: 'CalculatorView',
      useCases: [
        WidgetbookUseCase(name: 'as it opens', builder: (context) => _calculator(context, const CalculatorState())),
        WidgetbookUseCase(
          name: 'a sum being written',
          builder: (context) => _calculator(context, _writing('12 × 3 + 1/4')),
        ),
        WidgetbookUseCase(
          name: 'sums done on the tape',
          builder: (context) =>
              _calculator(context, CalculatorState(tape: _tape, answer: _tape.last.value, settled: true)),
        ),
        WidgetbookUseCase(
          name: 'a sum with no answer',
          builder: (context) =>
              _calculator(context, const CalculatorState(sum: '1 ÷ 0', error: Invalid.divisionByZero)),
        ),
      ],
    ),
  ],
);

/// The state while typing [sum], with its live result.
CalculatorState _writing(String sum) => CalculatorState(
  sum: sum,
  tape: _tape,
  answer: switch (evaluate(sum)) {
    Value(:final value, worked: true) => value,
    _ => null,
  },
);

final _tape = [
  for (final sum in ['0.1 + 0.2', '1/3 + 1/6', '2400 × 1.2', '15% × 80'])
    if (evaluate(sum) case Value(:final value)) TapeEntry(tidy(sum), value),
];

Widget _calculator(BuildContext context, CalculatorState state) {
  final frameless = context.knobs.boolean(label: 'frameless window', initialValue: true);
  return framed(
    window,
    _Calculator(
      state: state,
      // The window's frame is the view's to draw when it has none.
      frameless: frameless,
    ),
  );
}

/// The calculator view, with its field holding [state]'s sum.
class _Calculator extends StatefulWidget {
  const _Calculator({required this.state, required this.frameless});

  final CalculatorState state;
  final bool frameless;

  @override
  State<_Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends State<_Calculator> {
  late final _input = TextEditingController(text: widget.state.sum);

  @override
  void didUpdateWidget(_Calculator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.sum != oldWidget.state.sum) _input.text = widget.state.sum;
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CalculatorView(
    state: widget.state,
    input: _input,
    onInsert: ignore,
    onBracket: ignore,
    onToggleSign: ignore,
    onBackspace: ignore,
    onClear: ignore,
    onEquals: ignore,
    onReuse: ignore,
    onCopy: ignore,
    onClearTape: ignore,
    onClose: widget.frameless ? ignore : null,
    onBeginMove: widget.frameless ? ignore : null,
    onBeginResize: widget.frameless ? ignore : null,
  );
}
