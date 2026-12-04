// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/_window.dart';

import '../core/theme.dart';
import '../note/note_page.dart';
import '../notes_list/notes_list.dart';
import 'app_view_model.dart';

/// The app: one process, a list of every note, and a window per open note,
/// as [NotesAppViewModel] has them.
class KlakuNotesApp extends StatefulWidget {
  const KlakuNotesApp({required this.viewModel, this.requests = const ['show'], super.key});

  final NotesAppViewModel viewModel;

  /// What this launch asked for; see [NotesAppViewModel.handle].
  final List<String> requests;

  @override
  State<KlakuNotesApp> createState() => _KlakuNotesAppState();
}

class _KlakuNotesAppState extends State<KlakuNotesApp> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.start(widget.requests);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.viewModel;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => ViewCollection(
        views: [
          if (app.list case final list?)
            RegularWindow(
              key: const ValueKey('list'),
              controller: list.controller,
              child: themedApp(
                NotesList(
                  viewModel: list.viewModel,
                  onNew: app.newNote,
                  onOpen: app.openNote,
                  onDelete: app.deleteNote,
                  notesFolder: app.notesFolder,
                  onChangeFolder: app.changeNotesFolder,
                  onClose: app.listIsFrameless ? app.closeList : null,
                  onBeginMove: app.listIsFrameless ? app.beginListMove : null,
                  onBeginResize: app.listIsFrameless ? app.beginListResize : null,
                ),
              ),
            ),
          for (final note in app.notes)
            RegularWindow(
              key: ValueKey(note.viewModel.id),
              controller: note.controller,
              child: themedApp(
                NotePage(
                  viewModel: note.viewModel,
                  onNew: app.newNote,
                  onClose: () => app.closeNote(note.viewModel.id),
                  onDelete: () => app.deleteNote(note.viewModel.id),
                  onShowList: app.showList,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
