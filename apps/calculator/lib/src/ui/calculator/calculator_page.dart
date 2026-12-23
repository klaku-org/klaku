import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_window/klaku_window.dart';

import 'calculator_view.dart';
import 'calculator_view_model.dart';

/// The calculator screen: draws [CalculatorView] from the view model's state as
/// it changes, sends key presses to the view model, and window moves to
/// [window]. It owns the view model it is given, and disposes it when it goes.
class CalculatorPage extends StatelessWidget {
  const CalculatorPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final CalculatorViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame: the
  /// header moves and closes the window, and the edges resize it.
  final AppWindow window;

  @override
  Widget build(BuildContext context) {
    final frameless = window.frameless;
    return ViewModelScope(
      create: () => viewModel,
      builder: (context, vm) => CalculatorView(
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
