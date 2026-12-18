import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../app/app_view_model.dart';
import 'words_view.dart';

/// The words learned at work: [WordsView] over the app's view model, as
/// the words change.
class WordsPage extends StatelessWidget {
  const WordsPage({required this.viewModel, super.key});

  static Route<void> route(AppViewModel viewModel) => KPageRoute<void>(builder: (_) => WordsPage(viewModel: viewModel));

  final AppViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: viewModel.words,
        builder: (context, _) => WordsView(
          words: viewModel.words.words.learned,
          onAdd: viewModel.add,
          onForget: viewModel.forget,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      );
}
