import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'package:klaku_window/klaku_window.dart';
import '../../domain/settings.dart';
import '../core/notes_theme.dart';
import 'notes_folder_dialog.dart';
import 'settings_view_model.dart';

/// Every setting on one page, under a label for each part of the app. A
/// change takes effect as it is made; only moving the notes asks first,
/// since it starts the app again.
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.viewModel, this.onClose, this.onBeginMove, this.onBeginResize, super.key});

  final SettingsViewModel viewModel;

  /// What a frameless window needs in place of a frame, as on the notes
  /// list; each is left out when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    Widget page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowTitle(title: 'settings', onDragStart: onBeginMove, onClose: onClose),
        const KDivider(),
        Expanded(
          child: ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) {
              final settings = viewModel.settings;
              return ListView(
                padding: const EdgeInsets.only(bottom: KSpace.s24),
                children: [
                  if (viewModel.canChangeNotesFolder) ...[
                    const KSectionLabel('Notes'),
                    KListRow(
                      title: const Text('Notes folder'),
                      subtitle: Text(shortenedPath(viewModel.notesFolder)),
                      trailing: KButton(
                        label: 'Change…',
                        onPressed: () => showNotesFolderDialog(
                          context,
                          current: viewModel.notesFolder,
                          onChange: viewModel.changeNotesFolder,
                        ),
                      ),
                    ),
                  ],
                  const KSectionLabel('Appearance'),
                  KSetting(
                    title: 'Colour of new notes',
                    child: NoteColorPicker(selected: settings.defaultColor, onSelected: viewModel.setDefaultColor),
                  ),
                  KSetting(
                    title: 'Text size',
                    child: KSegmented<TextSize>(
                      label: 'Text size',
                      segments: [for (final size in TextSize.values) KSegment(value: size, label: size.label)],
                      selected: settings.textSize,
                      onChanged: viewModel.setTextSize,
                    ),
                  ),
                  if (viewModel.canStartAtLogin) ...[
                    const KSectionLabel('Startup'),
                    KListRow(
                      title: const Text('Start at login'),
                      subtitle: const Text('Reopens the notes you left open'),
                      semanticsToggled: viewModel.startsAtLogin,
                      onPressed: () => viewModel.setStartsAtLogin(!viewModel.startsAtLogin),
                      trailing: ExcludeSemantics(
                        child: KSwitch(value: viewModel.startsAtLogin, onChanged: viewModel.setStartsAtLogin),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
    page = KNarrowest(child: page);
    if (onBeginResize case final resize?) page = ResizeFrame(enabled: true, onResize: resize, child: page);
    return page;
  }
}

