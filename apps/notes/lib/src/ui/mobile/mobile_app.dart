import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../core/notes_theme.dart';
import '../note/note_page.dart';
import '../notes_list/notes_list_page.dart';
import '../settings/settings_page.dart';
import 'mobile_app_view_model.dart';

const _listKey = ValueKey('list');
const _settingsKey = ValueKey('settings');

/// The app on a phone: the notes list, and a note or the settings over it,
/// as [MobileAppViewModel] has them. Back, and the pages' own close
/// buttons, return to the list.
class MobileApp extends StatelessWidget {
  const MobileApp({required this.viewModel, super.key});

  final MobileAppViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: viewModel.settings,
        builder: (context, _) => notesApp(
          textScale: viewModel.settings.settings.textSize.scale,
          Builder(
            // The status bar's icons dark on a light page, light on a dark one.
            builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: (KlakuTheme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                  .copyWith(statusBarColor: const Color(0x00000000)),
              child: _Pages(viewModel),
            ),
          ),
        ),
      );
}

class _Pages extends StatefulWidget {
  const _Pages(this.app);

  final MobileAppViewModel app;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    // The pages are a navigator of their own inside the app's, so Back
    // reaches them rather than leaving the app.
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => _navigator.currentState?.maybePop(),
      child: ListenableBuilder(
        listenable: app,
        builder: (context, _) => Navigator(
          key: _navigator,
          pages: [
            KRoutePage(
              key: _listKey,
              child: KPage(
                child: NotesListPage(
                  viewModel: app.list,
                  onNew: app.newNote,
                  onOpen: app.openNote,
                  onDelete: app.deleteNote,
                  onShowSettings: app.showSettings,
                ),
              ),
            ),
            if (app.note case final note?)
              KRoutePage(
                key: ValueKey(note.id),
                // A page, so the note gives way to the keyboard.
                child: ListenableBuilder(
                  listenable: note,
                  builder: (context, page) => KPage(background: note.note?.color.swatchIn(context).paper, child: page!),
                  child: NotePage(
                    viewModel: note,
                    onClose: app.closeNote,
                    onDelete: () => app.deleteNote(note.id),
                  ),
                ),
              ),
            if (app.settingsPage case final settings?)
              KRoutePage(
                key: _settingsKey,
                child: KPage(child: SettingsPage(viewModel: settings, onClose: app.closeSettings)),
              ),
          ],
          onDidRemovePage: (page) {
            if (page.key == _settingsKey) {
              app.closeSettings();
            } else if (page.key != _listKey) {
              app.closeNote();
            }
          },
        ),
      ),
    );
  }
}
