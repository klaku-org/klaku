import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import 'calculator_view.dart';
import 'calculator_view_model.dart';

/// The calculator's screen at work: [CalculatorView], drawn from the view
/// model as it changes, its presses going to it, and the window's moves to
/// [window].
class CalculatorPage extends StatelessWidget {
  const CalculatorPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final CalculatorViewModel viewModel;

  /// The window the page fills. Frameless, the page draws its frame: the
  /// header moves and closes it, and its edges resize it.
  final AppWindow window;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final frameless = window.frameless;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => CalculatorView(
        state: vm.state,
        input: vm.input,
        formatter: vm.formatter,
        onInsert: vm.insert,
        onBracket: vm.bracket,
        onToggleSign: vm.toggleSign,
        onBackspace: vm.backspace,
        onClear: vm.clear,
        onEquals: vm.equals,
        onReuse: vm.reuse,
        onCopy: () {
          if (vm.copyText case final text?) Clipboard.setData(ClipboardData(text: text));
        },
        onClearTape: vm.clearTape,
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
