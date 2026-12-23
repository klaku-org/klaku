import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../../domain/entry.dart';
import '../add/add_here_view.dart';
import '../core/move_dialog.dart';
import '../core/name_dialog.dart';
import '../core/notice_toast.dart';
import '../strings.dart';
import 'home_settings_view.dart';
import 'home_view.dart';
import 'home_view_model.dart';

/// Files as a phone's home screen: [HomeView] over [viewModel]. A folder on the
/// desktop opens as a page on top, which the Home button closes. Notices show
/// as toasts. It owns the view model it is given: it starts it, and disposes
/// it when it goes.
class HomePage extends StatefulWidget {
  const HomePage({required this.viewModel, super.key});

  final HomeViewModel viewModel;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _view = GlobalKey<HomeViewState>();
  StreamSubscription<void>? _toDesktop;

  HomeViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    // Home pressed: whatever is open over home, a sheet or a dialog, closes.
    _toDesktop = _vm.toDesktop.listen((_) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _toDesktop?.cancel();
    super.dispose();
  }

  Future<void> _add(BuildContext anchor, (int, int)? cell) => showKSheet<void>(
    context: anchor,
    title: stringsOf(context).addHereTitle,
    builder: (sheet) => AddHereView(
      folder: 'Documents/Desktop',
      onFolder: () {
        Navigator.of(sheet).pop();
        showNameDialog(
          context,
          title: stringsOf(context).newFolder,
          action: stringsOf(context).make,
          initial: stringsOf(context).newFolder,
          onName: _vm.desktop.newFolder,
        );
      },
      onApp: () {
        Navigator.of(sheet).pop();
        _view.currentState?.show(HomeView.appsPage);
      },
    ),
  );

  // Read again as the setting changes, from here or another app.
  Future<void> _settings() => showKSheet<void>(
    context: context,
    title: stringsOf(context).settings,
    builder: (sheet) => ViewModelScope.value(
      value: _vm,
      builder: (context, vm) =>
          HomeSettingsView(transparency: vm.state.transparency, onTransparency: vm.setTransparency),
    ),
  );

  Future<void> _move(Entry entry) => showMoveDialog(
    context,
    what: entry.name,
    destinations: _vm.desktop.destinationsFor({entry.name}),
    onMove: (path) => _vm.desktop.moveTo({entry.name}, path),
  );

  @override
  Widget build(BuildContext context) => ViewModelScope(
    create: () => _vm,
    toast: noticeToast,
    builder: (context, _) => HomeView(
      key: _view,
      state: _vm.state,
      onOpen: _vm.open,
      onLaunch: _vm.launch,
      onSearch: _vm.search,
      onPin: _vm.pin,
      onArrange: _vm.desktop.arrange,
      onResize: _vm.desktop.resize,
      onRecolour: _vm.desktop.recolour,
      onRename: (entry) => showNameDialog(
        context,
        title: stringsOf(context).rename,
        action: stringsOf(context).rename,
        initial: entry.name,
        onName: (name) => _vm.desktop.rename(entry, name),
      ),
      onMove: _move,
      onTrash: (entry) => _vm.desktop.trash({entry.name}),
      onAdd: _add,
      onSettings: _settings,
      toDesktop: _vm.toDesktop,
    ),
  );
}
