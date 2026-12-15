import 'package:flutter/widgets.dart';

import 'setup_view.dart';
import 'setup_view_model.dart';

/// Setting the keyboard up at work: [SetupView], drawn from the view model
/// and the words as they change, asking the system where it stands once
/// opened.
class SetupPage extends StatefulWidget {
  const SetupPage({required this.viewModel, super.key});

  final SetupViewModel viewModel;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  SetupViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.words]),
        builder: (context, _) => SetupView(
          step: _vm.step,
          words: _vm.words.words.learned,
          onTurnOn: _vm.turnOn,
          onChoose: _vm.choose,
          onAdd: _vm.add,
          onForget: _vm.forget,
        ),
      );
}
