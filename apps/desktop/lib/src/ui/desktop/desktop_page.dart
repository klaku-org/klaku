import 'package:flutter/widgets.dart';

import 'desktop_view.dart';
import 'desktop_view_model.dart';

/// The running desktop: the view, given the view model's state and callbacks.
class DesktopPage extends StatelessWidget {
  const DesktopPage({required this.viewModel, this.content, super.key});

  final DesktopViewModel viewModel;

  /// See [DesktopView.content].
  final Widget? Function(int id)? content;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => DesktopView(
        state: viewModel.state,
        content: content,
        onFocus: viewModel.onFocus,
        onClose: viewModel.onClose,
        onMinimize: viewModel.onMinimize,
        onMaximize: viewModel.onMaximize,
        onMoveStart: viewModel.onMoveStart,
        onResizeStart: viewModel.onResizeStart,
        onPanelPressed: viewModel.onPanelPressed,
        onPointerDown: viewModel.onPointerDown,
        onPointerMove: viewModel.onPointerMove,
        onPointerUp: viewModel.onPointerUp,
        onDeskSize: viewModel.onDeskSize,
        onContent: viewModel.onContent,
        onCycle: viewModel.onCycle,
        onCycleDone: viewModel.onCycleDone,
        onSnap: viewModel.onSnap,
      ),
    );
  }
}
