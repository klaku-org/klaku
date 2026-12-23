import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../app/app_view_model.dart';
import 'words_view.dart';

/// The running word list: draws [WordsView] from the app's view model as the
/// words change.
class WordsPage extends StatelessWidget {
  const WordsPage({required this.viewModel, super.key});

  static Route<void> route(AppViewModel viewModel) => KPageRoute<void>(builder: (_) => WordsPage(viewModel: viewModel));

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) => ViewModelScope.value(
    value: viewModel,
    builder: (context, vm) => WordsView(
      words: vm.words.words.learned,
      onAdd: vm.add,
      onForget: vm.forget,
      onBack: () => Navigator.of(context).maybePop(),
    ),
  );
}
