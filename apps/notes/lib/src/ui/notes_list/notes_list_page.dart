import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import 'notes_list_view.dart';
import 'notes_list_view_model.dart';

/// The notes list at work: [NotesListView], drawn from the view model as
/// the notes change, its search going to it.
class NotesListPage extends StatelessWidget {
  const NotesListPage({
    required this.viewModel,
    required this.onNew,
    required this.onOpen,
    required this.onDelete,
    this.onShowSettings,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    super.key,
  });

  final NotesListViewModel viewModel;
  final VoidCallback onNew;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onDelete;

  /// As on [NotesListView]: each left out when null.
  final VoidCallback? onShowSettings;
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) => NotesListView(
          notes: viewModel.notes,
          searching: viewModel.isSearching,
          onSearch: viewModel.search,
          onNew: onNew,
          onOpen: onOpen,
          onDelete: onDelete,
          onShowSettings: onShowSettings,
          onClose: onClose,
          onBeginMove: onBeginMove,
          onBeginResize: onBeginResize,
        ),
      );
}
