import 'package:flutter/widgets.dart';
import 'package:klaku_window/klaku_window.dart';

import '../connect_view_model.dart';
import '../pair/pair_page.dart';
import 'devices_view.dart';

/// The running devices screen: draws [DevicesView] from the view model,
/// reaching the service when it opens, with pairing opening over it.
class DevicesPage extends StatefulWidget {
  const DevicesPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final ConnectViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.start();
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
        onPing: vm.ping,
        onRetry: vm.start,
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
