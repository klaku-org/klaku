import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import '../folder/entries.dart' show FolderLook;
import '../folder/folder_view_model.dart';
import 'files_window_view.dart';

/// Files in a desktop window: draws [FilesWindowView] from the view model as it
/// changes, with the note being edited in its tile, sends presses to it, shows its notices as toasts, and sends window
/// moves to [window]. Alt+← goes back, Alt+→ forward, Alt+↑ up, and F5 reloads
/// the folder.
class FilesWindowPage extends StatefulWidget {
  const FilesWindowPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final FolderViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  State<FilesWindowPage> createState() => _FilesWindowPageState();
}

class _FilesWindowPageState extends State<FilesWindowPage> {
  StreamSubscription<FilesNotice>? _notices;

  FolderViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _notices = vm.notices.listen((n) {
      if (mounted) showKToast(context, KToast(message: n.message, action: n.action, onAction: n.onAction));
    });
  }

  @override
  void dispose() {
    _notices?.cancel();
    super.dispose();
  }

  Future<void> _add(BuildContext anchor, (int, int)? cell) => showKSheet<void>(
    context: anchor,
    title: 'add here',
    builder: (sheet) => AddHereView(
      folder: _shortened(vm.store.path ?? ''),
      onNote: () {
        Navigator.of(sheet).pop();
        vm.newNote();
      },
      onFolder: () {
        Navigator.of(sheet).pop();
        _newFolder();
      },
    ),
  );

  Future<void> _move(Set<String> names) => showMoveDialog(
    context,
    what: names.length == 1 ? names.single : '${names.length} items',
    destinations: vm.destinationsFor(names),
    onMove: (path) => vm.moveTo(names, path),
  );

  Future<void> _newFolder() =>
      showNameDialog(context, title: 'New folder', action: 'Make', initial: 'New folder', onName: vm.newFolder);

  /// [path] with the home folder abbreviated, e.g. `~/Desktop` instead of
  /// `/home/someone/Desktop`.
  String _shortened(String path) {
    final home = vm.environment.home;
    return path == home ? '~' : (path.startsWith('$home/') ? '~${path.substring(home.length)}' : path);
  }

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): vm.back,
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): vm.forward,
        const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): vm.up,
        const SingleActivator(LogicalKeyboardKey.f5): vm.store.reload,
      },
      child: Focus(
        autofocus: true,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) => FilesWindowView(
            folder: vm.state,
            places: vm.places,
            // Among tiles a note opens where it sits; in a list, in Notes.
            onOpen: vm.look == FolderLook.tiles ? vm.edit : vm.open,
            editor: vm.editing?.build(),
            onGo: vm.go,
            onBack: vm.canGoBack ? vm.back : null,
            onForward: vm.canGoForward ? vm.forward : null,
            onSearch: vm.search,
            onLook: vm.showAs,
            onSort: vm.sort,
            onArrange: vm.arrange,
            onResize: vm.resize,
            onAdd: _add,
            onRename: (entry) => showNameDialog(
              context,
              title: 'Rename',
              action: 'Rename',
              initial: entry.name,
              onName: (name) => vm.rename(entry, name),
            ),
            onMove: _move,
            onMoveTo: vm.moveTo,
            onMoveInto: vm.moveInto,
            onTrash: vm.trash,
            onEject: vm.eject,
            onKeep: vm.keep,
            onUnkeep: vm.unkeep,
            onClose: frameless ? window.close : null,
            onBeginMove: frameless ? window.beginMove : null,
            onBeginResize: frameless ? window.beginResize : null,
          ),
        ),
      ),
    );
  }
}
