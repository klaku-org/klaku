import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'keyboard_view.dart';
import 'keyboard_view_model.dart';

/// The running keyboard: draws [KeyboardView] from the view model as it
/// changes, and sends key presses to it. Android's keyboard window shows only
/// this; the demo shows it below a field.
class KeyboardPage extends StatelessWidget {
  const KeyboardPage({required this.viewModel, super.key});

  final KeyboardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ViewModelScope.value(
      value: viewModel,
      builder: (context, vm) => KeyboardView(
        state: vm.state,
        onType: vm.type,
        onSpace: vm.space,
        onBackspace: vm.backspace,
        onEnter: vm.enter,
        onShift: vm.pressShift,
        onTurnTo: vm.turnTo,
        onEmoji: (emoji, of) => vm.typeEmoji(emoji, of: of),
        onChoose: vm.choose,
        onAskToForget: vm.askToForget,
        onAnswerForget: (forget) => vm.answerForget(forget: forget),
        onChooseKeyboard: vm.chooseKeyboard,
        onDrawn: vm.drawnAt,
      ),
    );
  }
}
