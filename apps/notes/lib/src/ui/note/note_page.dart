import 'package:flutter/widgets.dart';

import 'note_view.dart';
import 'note_view_model.dart';

/// One note at work: [NoteView], drawn from the view model as the note and
/// its host change, its edits going to it, and its moves to the host.
class NotePage extends StatelessWidget {
  const NotePage({
    required this.viewModel,
    required this.onDelete,
    this.onNew,
    this.onClose,
    this.onShowList,
    this.onShowSettings,
    super.key,
  });

  final NoteViewModel viewModel;
  final VoidCallback onDelete;

  /// Commands a host may not have; each is left out of the note when null.
  final VoidCallback? onNew;
  final VoidCallback? onClose;
  final VoidCallback? onShowList;
  final VoidCallback? onShowSettings;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final host = vm.host;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final note = vm.note;
        if (note == null) return const SizedBox.shrink();
        return NoteView(
          note: note,
          active: vm.isActive,
          autofocus: vm.autofocus,
          onTextChanged: vm.setText,
          onColorChanged: vm.setColor,
          onDelete: onDelete,
          onNew: onNew,
          onClose: onClose,
          onShowList: onShowList,
          onShowSettings: onShowSettings,
          onBeginMove: host.canDrag ? () => host.beginMove(context) : null,
          onBeginResize: host.canDrag ? (edge) => host.beginResize(context, edge) : null,
        );
      },
    );
  }
}
