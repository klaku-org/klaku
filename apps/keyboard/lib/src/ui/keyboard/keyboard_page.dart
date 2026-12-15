import 'package:flutter/widgets.dart';

import 'keyboard_view.dart';
import 'keyboard_view_model.dart';

/// The keyboard at work: [KeyboardView], drawn from the view model as it
/// changes, each key going to it. Android's keyboard window holds this
/// alone; the demo, under a field.
class KeyboardPage extends StatelessWidget {
  const KeyboardPage({required this.viewModel, super.key});

  final KeyboardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => KeyboardView(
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
