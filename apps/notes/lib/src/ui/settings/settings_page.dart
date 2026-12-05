import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/material.dart';

import '../../domain/note_edge.dart';
import '../../domain/settings.dart';
import '../core/color_row.dart';
import '../core/resize_frame.dart';
import '../core/theme.dart';
import 'notes_folder_dialog.dart';
import 'settings_view_model.dart';

/// Every setting on one page, under a heading for each part of the app. A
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
    final theme = Theme.of(context);
    Widget page = Scaffold(
      backgroundColor: panelBackground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              // The header is what the window is dragged by, as the list's is.
              if (onBeginMove case final move?)
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (event) {
                      if (event.buttons == kPrimaryButton) move();
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 8, 4),
                child: Row(
                  children: [
                    Expanded(child: Text('Settings', style: theme.textTheme.titleLarge)),
                    if (onClose case final close?)
                      IconButton(icon: const Icon(Icons.close), tooltip: 'Close', onPressed: close),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) {
                final settings = viewModel.settings;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                  children: [
                    if (viewModel.canChangeNotesFolder) ...[
                    const _Heading('Notes'),
                    ListTile(
                      title: const Text('Notes folder'),
                      subtitle: Text(shortenedPath(viewModel.notesFolder)),
                      trailing: OutlinedButton(
                        onPressed: () => showNotesFolderDialog(
                          context,
                          current: viewModel.notesFolder,
                          onChange: viewModel.changeNotesFolder,
                        ),
                        child: const Text('Change…'),
                      ),
                    ),
                    ],
                    const _Heading('Appearance'),
                    ListTile(
                      title: const Text('Colour of new notes'),
                      subtitle: Align(
                        alignment: Alignment.centerLeft,
                        child: ColorRow(
                          selected: settings.defaultColor,
                          onSelected: viewModel.setDefaultColor,
                          // Flush with the words above it.
                          padding: const EdgeInsets.only(top: 8),
                        ),
                      ),
                    ),
                    ListTile(
                      title: const Text('Text size'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SegmentedButton<TextSize>(
                          showSelectedIcon: false,
                          segments: [
                            for (final size in TextSize.values) ButtonSegment(value: size, label: Text(size.label)),
                          ],
                          selected: {settings.textSize},
                          onSelectionChanged: (chosen) => viewModel.setTextSize(chosen.single),
                        ),
                      ),
                    ),
                    if (viewModel.canStartAtLogin) ...[
                      const _Heading('Startup'),
                      SwitchListTile(
                        title: const Text('Start at login'),
                        subtitle: const Text('Reopens the notes you left open'),
                        value: viewModel.startsAtLogin,
                        onChanged: viewModel.setStartsAtLogin,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
    if (onBeginResize case final resize?) page = ResizeFrame(enabled: true, onResize: resize, child: page);
    return page;
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}
