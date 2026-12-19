import 'package:flutter/widgets.dart';
import 'package:klaku_notes/notes.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../folder/folder_view_model.dart';

/// Shows the note [start] begins editing in [viewModel], a note opened or a new
/// one, as a page over the folder, as on a phone, where a tile is too small to
/// type in. The page goes with Back, and with the note's own back button or
/// its deletion, which stop the editing. Anything [start] opens elsewhere, not
/// being a note, shows nothing here.
Future<void> showNote(BuildContext context, FolderViewModel viewModel, Future<void> Function() start) async {
  await start();
  final note = viewModel.editing;
  if (note == null || !context.mounted) return;
  await Navigator.of(context).push(
    KPageRoute<void>(
      builder: (_) => _NotePage(viewModel: viewModel, note: note),
    ),
  );
  if (identical(viewModel.editing, note)) viewModel.stopEditing();
}

/// [note] filling the page, until [viewModel] stops editing it.
class _NotePage extends StatefulWidget {
  const _NotePage({required this.viewModel, required this.note});

  final FolderViewModel viewModel;
  final OpenNote note;

  @override
  State<_NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<_NotePage> {
  var _closing = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_closeIfDone);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_closeIfDone);
    super.dispose();
  }

  void _closeIfDone() {
    if (_closing || identical(widget.viewModel.editing, widget.note)) return;
    // Already going, by Back: popping again would take the folder with it.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => widget.note.buildPage();
}
