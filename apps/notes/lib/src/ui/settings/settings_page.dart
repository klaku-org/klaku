import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/note_edge.dart';
import '../../domain/settings.dart';
import '../core/at_least.dart';
import '../core/notes_theme.dart';
import '../core/resize_frame.dart';
import '../core/window_bar.dart';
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
  final ValueChanged<NoteEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    Widget page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowTitle(title: 'settings', onDragStart: onBeginMove, onClose: onClose),
        KDivider(indent: KlakuTheme.of(context).density.gutter),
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
                  _Setting(
                    title: 'Colour of new notes',
                    child: NoteColorPicker(selected: settings.defaultColor, onSelected: viewModel.setDefaultColor),
                  ),
                  _Setting(
                    title: 'Text size',
                    child: KSegmented<TextSize>(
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
    page = AtLeastWide(width: 240, child: page);
    if (onBeginResize case final resize?) page = ResizeFrame(enabled: true, onResize: resize, child: page);
    return page;
  }
}

/// A setting whose control goes under its name, ruled off as a row is.
class _Setting extends StatelessWidget {
  const _Setting({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final density = theme.density;
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.colors.rule))),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: density.gutter, vertical: density.rowPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.typography.strong.copyWith(color: theme.colors.ink)),
            const SizedBox(height: KSpace.s8),
            child,
          ],
        ),
      ),
    );
  }
}
