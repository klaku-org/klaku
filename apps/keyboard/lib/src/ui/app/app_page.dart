import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/setup_step.dart';
import '../settings/settings_view.dart';
import '../setup/setup_view.dart';
import '../words/words_page.dart';
import 'app_view_model.dart';

/// The app at work: until the keyboard is set up, [SetupView]; then
/// [SettingsView], the words opening over it. Asks the system where it
/// stands once opened, and nothing is drawn until it has said.
class AppPage extends StatefulWidget {
  const AppPage({required this.viewModel, super.key});

  final AppViewModel viewModel;

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  AppViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.words, _vm.settings]),
        builder: (context, _) => switch (_vm.step) {
          null => const KPage(child: SizedBox.expand()),
          SetupStep.chosen => SettingsView(
              words: _vm.words.words.learned.length,
              autocorrect: _vm.settings.autocorrect,
              onWords: () => Navigator.of(context).push(WordsPage.route(_vm)),
              onAutocorrect: _vm.setAutocorrect,
              onChoose: _vm.choose,
            ),
          final step => SetupView(step: step, onTurnOn: _vm.turnOn, onChoose: _vm.choose),
        },
      );
}
