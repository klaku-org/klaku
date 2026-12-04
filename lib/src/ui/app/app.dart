// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/_window.dart';

import '../core/theme.dart';
import '../note/note_page.dart';
import '../notes_list/notes_list.dart';
import '../settings/settings_page.dart';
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
    // Rebuilt for the settings too: a new text size reaches every window.
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.settings]),
      builder: (context, _) {
        final textScale = app.settings.settings.textSize.scale;
        final frameless = app.panelsAreFrameless;
        return ViewCollection(
          views: [
            if (app.list case final list?)
              RegularWindow(
                key: const ValueKey('list'),
                controller: list.controller,
                child: themedApp(
                  textScale: textScale,
                  NotesList(
                    viewModel: list.viewModel,
                    onNew: app.newNote,
                    onOpen: app.openNote,
                    onDelete: app.deleteNote,
                    onShowSettings: app.showSettings,
                    onClose: frameless ? app.closeList : null,
                    onBeginMove: frameless ? () => app.beginMove(list.controller) : null,
                    onBeginResize: frameless ? (edge) => app.beginResize(list.controller, edge) : null,
                  ),
                ),
              ),
            for (final note in app.notes)
              RegularWindow(
                key: ValueKey(note.viewModel.id),
                controller: note.controller,
                child: themedApp(
                  textScale: textScale,
                  NotePage(
                    viewModel: note.viewModel,
                    onNew: app.newNote,
                    onClose: () => app.closeNote(note.viewModel.id),
                    onDelete: () => app.deleteNote(note.viewModel.id),
                    onShowList: app.showList,
                    onShowSettings: app.showSettings,
                  ),
                ),
              ),
            if (app.settingsWindow case final settings?)
              RegularWindow(
                key: const ValueKey('settings'),
                controller: settings.controller,
                child: themedApp(
                  textScale: textScale,
                  SettingsPage(
                    viewModel: settings.viewModel,
                    onClose: frameless ? app.closeSettings : null,
                    onBeginMove: frameless ? () => app.beginMove(settings.controller) : null,
                    onBeginResize: frameless ? (edge) => app.beginResize(settings.controller, edge) : null,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
