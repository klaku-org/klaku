import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import 'notes_folder_dialog.dart';
import 'settings_view.dart';
import 'settings_view_model.dart';

/// The settings at work: [SettingsView], drawn from the view model as the
/// settings change, each change going to it, and the notes folder asked
/// for in a dialog.
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.viewModel, this.onClose, this.onBeginMove, this.onBeginResize, super.key});

  final SettingsViewModel viewModel;

  /// As on [SettingsView]: each left out when null.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => SettingsView(
        settings: vm.settings,
        notesFolder: shortenedPath(vm.notesFolder),
        startsAtLogin: vm.startsAtLogin,
        onDefaultColorChanged: vm.setDefaultColor,
        onTextSizeChanged: vm.setTextSize,
        onChangeNotesFolder: vm.canChangeNotesFolder
            ? () => showNotesFolderDialog(context, current: vm.notesFolder, onChange: vm.changeNotesFolder)
            : null,
        onStartsAtLoginChanged: vm.canStartAtLogin ? vm.setStartsAtLogin : null,
        onClose: onClose,
        onBeginMove: onBeginMove,
        onBeginResize: onBeginResize,
      ),
    );
  }
}
