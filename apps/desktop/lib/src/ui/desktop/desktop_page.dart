import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import 'desktop_view.dart';
import 'desktop_view_model.dart';

/// The running desktop: the view, given the view model's state and callbacks.
/// It owns the view model it is given, and disposes it when it goes.
class DesktopPage extends StatelessWidget {
  const DesktopPage({required this.viewModel, this.content, super.key});

  final DesktopViewModel viewModel;

  /// See [DesktopView.content].
  final Widget? Function(int id)? content;

  @override
  Widget build(BuildContext context) {
    return ViewModelScope(
      create: () => viewModel,
      builder: (context, vm) => DesktopView(
        state: vm.state,
        content: content,
        onFocus: vm.onFocus,
        onClose: vm.onClose,
        onMinimize: vm.onMinimize,
        onMaximize: vm.onMaximize,
        onMoveStart: vm.onMoveStart,
        onResizeStart: vm.onResizeStart,
        onPanelPressed: vm.onPanelPressed,
        onPointerDown: vm.onPointerDown,
        onPointerMove: vm.onPointerMove,
        onPointerUp: vm.onPointerUp,
        onDeskSize: vm.onDeskSize,
        onContent: vm.onContent,
        onCycle: vm.onCycle,
        onCycleDone: vm.onCycleDone,
        onSnap: vm.onSnap,
      ),
    );
  }
}
