import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import '../core/notice_toast.dart';
import '../folder/folder_view_model.dart';
import '../strings.dart';
import 'files_window_view.dart';

/// Files in a desktop window: draws [FilesWindowView] from the view model as it
/// changes, sends presses to it, shows its notices as toasts, and sends window
/// moves to [window]. Its keys are its view model's commands' (Alt+← back,
/// Alt+→ forward, Alt+↑ up, F5 reload). It owns the view model it is given: it starts it, and disposes
/// it when it goes.
class FilesWindowPage extends StatefulWidget {
  const FilesWindowPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final FolderViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  State<FilesWindowPage> createState() => _FilesWindowPageState();
}

class _FilesWindowPageState extends State<FilesWindowPage> {
  FolderViewModel get vm => widget.viewModel;

  Future<void> _add(BuildContext anchor, (int, int)? cell) => showKSheet<void>(
    context: anchor,
    title: stringsOf(context).addHereTitle,
    builder: (sheet) => AddHereView(
      folder: _shortened(vm.store.path ?? ''),
      onFolder: () {
        Navigator.of(sheet).pop();
        _newFolder();
      },
    ),
  );

  Future<void> _move(Set<String> names) => showMoveDialog(
    context,
    what: names.length == 1 ? names.single : stringsOf(context).items(names.length),
    destinations: vm.destinationsFor(names),
    onMove: (path) => vm.moveTo(names, path),
  );

  Future<void> _newFolder() => showNameDialog(
    context,
    title: stringsOf(context).newFolder,
    action: stringsOf(context).make,
    initial: stringsOf(context).newFolder,
    onName: vm.newFolder,
  );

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
    return ViewModelScope(
      create: () => vm,
      toast: noticeToast,
      builder: (context, vm) => FilesWindowView(
        folder: vm.state,
        places: vm.places,
        onOpen: vm.open,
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
          title: stringsOf(context).rename,
          action: stringsOf(context).rename,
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
    );
  }
}
