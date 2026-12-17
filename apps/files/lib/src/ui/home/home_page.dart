import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import '../folder/folder_page.dart';
import 'home_view.dart';
import 'home_view_model.dart';

/// Files as a phone's home at work: [HomeView] over [viewModel]. A folder
/// on the desktop opens as a page over it, which the Home button closes.
/// Its notices are toasts.
class HomePage extends StatefulWidget {
  const HomePage({required this.viewModel, super.key});

  final HomeViewModel viewModel;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _view = GlobalKey<HomeViewState>();
  StreamSubscription<void>? _notices;
  StreamSubscription<void>? _toDesktop;

  HomeViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _notices = _vm.notices.listen((n) {
      if (mounted) showKToast(context, KToast(message: n.message, action: n.action, onAction: n.onAction));
    });
    // Home pressed: whatever is open over home closes.
    _toDesktop = _vm.toDesktop.listen((_) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _notices?.cancel();
    _toDesktop?.cancel();
    super.dispose();
  }

  void _open(Entry entry) {
    if (entry is FolderEntry) {
      Navigator.of(context).push(FolderPage.route(_vm.environment, _vm.desktop.store.pathOf(entry.name)));
    } else {
      _vm.desktop.open(entry);
    }
  }

  Future<void> _add(BuildContext anchor, (int, int)? cell) => showKSheet<void>(
        context: anchor,
        title: 'add here',
        builder: (sheet) => AddHereView(
          folder: 'Documents/Desktop',
          onNote: () {
            Navigator.of(sheet).pop();
            _vm.desktop.newNote();
          },
          onFolder: () {
            Navigator.of(sheet).pop();
            showNameDialog(context, title: 'New folder', action: 'Make', initial: 'New folder', onName: _vm.desktop.newFolder);
          },
          onApp: () {
            Navigator.of(sheet).pop();
            _view.currentState?.show(HomeView.appsPage);
          },
        ),
      );

  Future<void> _move(Entry entry) => showMoveDialog(
        context,
        what: entry.name,
        destinations: _vm.desktop.destinationsFor({entry.name}),
        onMove: (path) => _vm.desktop.moveTo({entry.name}, path),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => HomeView(
          key: _view,
          state: _vm.state,
          onOpen: _open,
          onLaunch: _vm.launch,
          onSearch: _vm.search,
          onPin: _vm.pin,
          onArrange: _vm.desktop.arrange,
          onResize: _vm.desktop.resize,
          onRecolour: _vm.desktop.recolour,
          onRename: (entry) => showNameDialog(context, title: 'Rename', action: 'Rename', initial: entry.name, onName: (name) => _vm.desktop.rename(entry, name)),
          onMove: _move,
          onTrash: (entry) => _vm.desktop.trash({entry.name}),
          onAdd: _add,
          toDesktop: _vm.toDesktop,
        ),
      );
}
