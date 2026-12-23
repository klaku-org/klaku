import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../../data/services/environment.dart';
import '../../domain/entry.dart';
import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import '../core/notice_toast.dart';
import '../strings.dart';
import 'folder_view.dart';
import 'folder_view_model.dart';

/// One folder on a phone: [FolderView] over its own view model, as a screen
/// pushed and popped. Opening a subfolder pushes the next page; a trail step
/// goes back to its page, or replaces this one if it's above where the pages
/// started. Notices show as toasts.
class FolderPage extends StatefulWidget {
  const FolderPage({required this.environment, required this.path, super.key});

  final FilesEnvironment environment;

  /// The folder to show.
  final String path;

  /// A route to the folder page at [path], named with the path, so trail steps
  /// can find it.
  static Route<void> route(FilesEnvironment environment, String path) => KPageRoute<void>(
    settings: RouteSettings(name: path, arguments: _folder),
    builder: (_) => FolderPage(environment: environment, path: path),
  );

  /// Marks a route as a folder page, as opposed to what's beneath them.
  static const _folder = #folder;

  @override
  State<FolderPage> createState() => _FolderPageState();
}

class _FolderPageState extends State<FolderPage> {
  /// Made, started and disposed by the scope in [build], before anything
  /// here can be pressed.
  late FolderViewModel _vm;

  void _open(Entry entry) {
    if (entry is FolderEntry) {
      Navigator.of(context).push(FolderPage.route(widget.environment, _vm.store.pathOf(entry.name)));
    } else {
      _vm.open(entry);
    }
  }

  /// Goes back to [path]'s page if it's on the stack; otherwise replaces the
  /// folder pages with that folder, since it's above where they started.
  /// Whatever is beneath the folder pages (home) stays, as does the first
  /// folder page, since there's nothing below it to go back to.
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
    title: stringsOf(context).addHereTitle,
    builder: (sheet) => AddHereView(
      folder: _shortened(_vm.store.path ?? ''),
      onFolder: () {
        Navigator.of(sheet).pop();
        showNameDialog(
          context,
          title: stringsOf(context).newFolder,
          action: stringsOf(context).make,
          initial: stringsOf(context).newFolder,
          onName: _vm.newFolder,
        );
      },
    ),
  );

  Future<void> _move(Set<String> names) => showMoveDialog(
    context,
    what: names.length == 1 ? names.single : stringsOf(context).items(names.length),
    destinations: _vm.destinationsFor(names),
    onMove: (path) => _vm.moveTo(names, path),
  );

  /// [path] relative to the home folder, e.g. `Documents/Desktop` instead of
  /// the full path.
  String _shortened(String path) {
    final home = widget.environment.home;
    return path.startsWith('$home/') ? path.substring(home.length + 1) : path;
  }

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () => _vm = FolderViewModel(widget.environment, at: widget.path),
    toast: noticeToast,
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
      onRename: (entry) => showNameDialog(
        context,
        title: stringsOf(context).rename,
        action: stringsOf(context).rename,
        initial: entry.name,
        onName: (name) => _vm.rename(entry, name),
      ),
      onMove: _move,
      onMoveTo: _vm.moveTo,
      onMoveInto: _vm.moveInto,
      onTrash: _vm.trash,
    ),
  );
}
