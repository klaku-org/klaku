import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/services/environment.dart';
import '../../domain/entry.dart';
import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import 'folder_view.dart';
import 'folder_view_model.dart';

/// One folder on a phone at work: [FolderView] over a view model of its
/// own, a screen gone into and come back out of. A folder in it opens as
/// the next page; a step of the trail goes back to its page, or, where it
/// is above the first, opens in place of it. Its notices are toasts.
class FolderPage extends StatefulWidget {
  const FolderPage({required this.environment, required this.path, super.key});

  final FilesEnvironment environment;

  /// The folder it shows.
  final String path;

  /// The page of the folder at [path], named by it, so a step of the trail
  /// finds it.
  static Route<void> route(FilesEnvironment environment, String path) =>
      KPageRoute<void>(settings: RouteSettings(name: path, arguments: _folder), builder: (_) => FolderPage(environment: environment, path: path));

  /// What marks a route as a folder's page, from what is under them.
  static const _folder = #folder;

  @override
  State<FolderPage> createState() => _FolderPageState();
}

class _FolderPageState extends State<FolderPage> {
  late final _vm = FolderViewModel(widget.environment)..startAt(widget.path);
  StreamSubscription<FilesNotice>? _notices;

  @override
  void initState() {
    super.initState();
    _notices = _vm.notices.listen((n) {
      if (mounted) showKToast(context, KToast(message: n.message, action: n.action, onAction: n.onAction));
    });
  }

  @override
  void dispose() {
    _notices?.cancel();
    _vm.dispose();
    super.dispose();
  }

  void _open(Entry entry) {
    if (entry is FolderEntry) {
      Navigator.of(context).push(FolderPage.route(widget.environment, _vm.store.pathOf(entry.name)));
    } else {
      _vm.open(entry);
    }
  }

  /// Back to the page of [path], where it is under this one; else that
  /// folder in place of the folders' pages, as it is above where they
  /// began. What is under them, not a folder's page, stays: home. The first
  /// page stays too, as there is nothing to go back to under it.
  void _go(String path) {
    final navigator = Navigator.of(context);
    var found = false;
    navigator.popUntil((route) {
      final folder = route.settings.arguments == FolderPage._folder;
      found = folder && route.settings.name == path;
      return found || !folder || route.isFirst;
    });
    if (!found) navigator.push(FolderPage.route(widget.environment, path));
  }

  Future<void> _add(BuildContext anchor, (int, int)? cell) => showKSheet<void>(
        context: anchor,
        title: 'add here',
        builder: (sheet) => AddHereView(
          folder: _shortened(_vm.store.path ?? ''),
          onNote: () {
            Navigator.of(sheet).pop();
            _vm.newNote();
          },
          onFolder: () {
            Navigator.of(sheet).pop();
            showNameDialog(context, title: 'New folder', action: 'Make', initial: 'New folder', onName: _vm.newFolder);
          },
        ),
      );

  Future<void> _move(Set<String> names) => showMoveDialog(
        context,
        what: names.length == 1 ? names.single : '${names.length} items',
        destinations: _vm.destinationsFor(names),
        onMove: (path) => _vm.moveTo(names, path),
      );

  /// `Documents/Desktop` rather than the whole of the path, as it reads.
  String _shortened(String path) {
    final home = widget.environment.home;
    return path.startsWith('$home/') ? path.substring(home.length + 1) : path;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => FolderView(
          state: _vm.state,
          onOpen: _open,
          onGo: _go,
          onSearch: _vm.search,
          onLook: _vm.showAs,
          onSort: _vm.sort,
          onArrange: _vm.arrange,
          onResize: _vm.resize,
          onRecolour: _vm.recolour,
          onAdd: _add,
          onRename: (entry) => showNameDialog(context, title: 'Rename', action: 'Rename', initial: entry.name, onName: (name) => _vm.rename(entry, name)),
          onMove: _move,
          onMoveTo: _vm.moveTo,
          onMoveInto: _vm.moveInto,
          onTrash: _vm.trash,
        ),
      );
}
