import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/setup_step.dart';
import '../settings/settings_view.dart';
import '../setup/setup_view.dart';
import '../words/words_page.dart';
import 'app_view_model.dart';

/// The running app: [SetupView] until the keyboard is set up, then
/// [SettingsView], with the word list opening over it. It owns the view model
/// it is given: it starts it, checking the setup status, draws nothing until
/// the system answers, and disposes it when it goes.
class AppPage extends StatelessWidget {
  const AppPage({required this.viewModel, super.key});

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () => viewModel,
    builder: (context, vm) => switch (vm.step) {
      null => const KPage(child: SizedBox.expand()),
      SetupStep.chosen => SettingsView(
        words: vm.words.words.learned.length,
        autocorrect: vm.autocorrect,
        onWords: () => Navigator.of(context).push(WordsPage.route(vm)),
        onAutocorrect: vm.setAutocorrect,
        onChoose: vm.choose,
      ),
      final step => SetupView(step: step, onTurnOn: vm.turnOn, onChoose: vm.choose),
    },
  );
}
