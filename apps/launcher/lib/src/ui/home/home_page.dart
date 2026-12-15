import 'package:flutter/widgets.dart';

import 'home_view.dart';
import 'home_view_model.dart';

/// The home screen at work: [HomeView], drawn from the view model as it
/// changes, its presses going to it.
class HomePage extends StatelessWidget {
  const HomePage({required this.viewModel, super.key});

  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => HomeView(
        state: vm.state,
        onLaunch: vm.launch,
        onSearch: vm.search,
        onArrange: vm.arrange,
        onPin: vm.pin,
        onUnpin: vm.unpin,
        onResize: vm.resize,
        onRecolour: vm.recolour,
        toStart: vm.toStart,
      ),
    );
  }
}
