import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../connect_view_model.dart';
import '../device/device_page.dart';
import '../pair/pair_page.dart';
import 'devices_view.dart';

/// The running devices screen: draws [DevicesView] from the view model,
/// reaching the service when it opens, with a device's page and pairing
/// opening over it, and the view model's notices shown as toasts.
class DevicesPage extends StatefulWidget {
  const DevicesPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final ConnectViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  StreamSubscription<String>? _notices;

  @override
  void initState() {
    super.initState();
    _notices = widget.viewModel.notices.listen((notice) {
      if (mounted) showKToast(context, KToast(message: notice));
    });
    widget.viewModel.start();
  }

  @override
  void dispose() {
    _notices?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final window = widget.window;
    final frameless = window.frameless;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => DevicesView(
        state: vm.devices,
        onPair: () => Navigator.of(context).push(PairPage.route(vm, window)),
        onOpen: (id) => Navigator.of(context).push(DevicePage.route(vm, id, window)),
        onRetry: vm.start,
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
