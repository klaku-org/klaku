import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../core/notes_theme.dart';
import '../note/note_page.dart';
import '../settings/settings_page.dart';
import 'mobile_app_view_model.dart';

const _closedKey = ValueKey('closed');
const _settingsKey = ValueKey('settings');

/// The phone app: a note, with the settings over it, as managed by
/// [MobileAppViewModel]. Back closes the settings, or else the note, which
/// leaves the app.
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
          value:
              (KlakuTheme.of(context).brightness == Brightness.dark
                      ? SystemUiOverlayStyle.light
                      : SystemUiOverlayStyle.dark)
                  .copyWith(statusBarColor: const Color(0x00000000)),
          child: _Pages(viewModel),
        ),
      ),
    ),
  );
}

class _Pages extends StatelessWidget {
  const _Pages(this.app);

  final MobileAppViewModel app;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    // Back is the app's: the settings close, or else the note, and with it
    // the app.
    builder: (context, _) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        app.settingsPage == null ? app.closeNote() : app.closeSettings();
      },
      child: Navigator(
        pages: [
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
                  onNew: app.newNote,
                  onShowSettings: app.showSettings,
                ),
              ),
            )
          else
            const KRoutePage(
              key: _closedKey,
              child: KPage(child: SizedBox.shrink()),
            ),
          if (app.settingsPage case final settings?)
            KRoutePage(
              key: _settingsKey,
              child: KPage(
                child: SettingsPage(viewModel: settings, onClose: app.closeSettings),
              ),
            ),
        ],
        onDidRemovePage: (page) {
          if (page.key == _settingsKey) app.closeSettings();
        },
      ),
    ),
  );
}
