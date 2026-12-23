import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../keyboard/keyboard_page.dart';
import '../keyboard/keyboard_view_model.dart';
import '../strings.dart';

/// A demo of the keyboard where it can't be the system keyboard (desktop and
/// web): a field with the keyboard below it, typing into it.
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
          KPageTitle(title: stringsOf(context).keyboard),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: grid.margin),
              child: KTextField(
                controller: controller,
                variant: KTextFieldVariant.bare,
                placeholder: stringsOf(context).typeHere,
                autofocus: true,
                maxLines: null,
                expands: true,
              ),
            ),
          ),
          KeyboardPage(viewModel: viewModel),
        ],
      ),
    );
  }
}
