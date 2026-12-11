import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../keyboard/keyboard_view.dart';
import '../keyboard/keyboard_view_model.dart';

/// The keyboard to try where it cannot be the system's, on the desktop and
/// the web: a field, and the keyboard under it typing into it.
class DemoPage extends StatelessWidget {
  const DemoPage({required this.viewModel, required this.controller, super.key});

  final KeyboardViewModel viewModel;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    return KPage(
      avoidKeyboard: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KPageTitle(title: 'keyboard'),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: grid.margin),
              child: KTextField(
                controller: controller,
                variant: KTextFieldVariant.bare,
                placeholder: 'Type here',
                autofocus: true,
                maxLines: null,
                expands: true,
              ),
            ),
          ),
          KeyboardView(viewModel: viewModel),
        ],
      ),
    );
  }
}
