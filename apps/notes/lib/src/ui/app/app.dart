import 'package:flutter/widgets.dart';

import '../core/notes_theme.dart';
import '../note/note_page.dart';
import '../notes_list/notes_list_page.dart';
import '../settings/settings_page.dart';
import 'app_view_model.dart';

/// The desktop app: one process, a list of all notes, and a window per open
/// note, as managed by [NotesAppViewModel].
class KlakuNotesApp extends StatefulWidget {
  const KlakuNotesApp({required this.viewModel, this.requests = const ['show'], super.key});

  final NotesAppViewModel viewModel;

  /// What this launch requested; see [NotesAppViewModel.handle].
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
        return app.present([
          if (app.list case final list?)
            (
              key: const ValueKey('list'),
              window: list.window,
              child: notesApp(
                textScale: textScale,
                NotesListPage(
                  viewModel: list.viewModel,
                  onNew: app.newNote,
                  onOpen: app.openNote,
                  onDelete: app.deleteNote,
                  onShowSettings: app.showSettings,
                  onClose: frameless ? app.closeList : null,
                  onBeginMove: frameless ? list.window.beginMove : null,
                  onBeginResize: frameless ? list.window.beginResize : null,
                ),
              ),
            ),
          for (final note in app.notes)
            (
              key: ValueKey(note.viewModel.id),
              window: note.window,
              child: notesApp(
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
            (
              key: const ValueKey('settings'),
              window: settings.window,
              child: notesApp(
                textScale: textScale,
                SettingsPage(
                  viewModel: settings.viewModel,
                  onClose: frameless ? app.closeSettings : null,
                  onBeginMove: frameless ? settings.window.beginMove : null,
                  onBeginResize: frameless ? settings.window.beginResize : null,
                ),
              ),
            ),
        ]);
      },
    );
  }
}
