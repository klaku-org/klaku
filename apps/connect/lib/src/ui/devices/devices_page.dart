import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';

import '../connect_view_model.dart';
import '../device/device_page.dart';
import '../pair/pair_page.dart';
import '../strings.dart';
import 'devices_view.dart';

/// The running devices screen: draws [DevicesView] from the view model, with a
/// device's page and pairing opening over it. It owns the view model it is
/// given: it starts it, reaching the service, shows its notices as toasts, and
/// disposes it when it goes.
class DevicesPage extends StatelessWidget {
  const DevicesPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  final ConnectViewModel viewModel;

  /// The window the page fills. If frameless, the page draws its own frame.
  final AppWindow window;

  @override
  Widget build(BuildContext context) {
    final frameless = window.frameless;
    return ViewModelScope(
      create: () => viewModel,
      toast: (context, ConnectNotice notice) => KToast(
        message: switch (notice) {
          Forgot(:final name) => stringsOf(context).forgot(name),
          ForgetFailed(:final name, :final detail) => stringsOf(context).couldNotForget(name, detail),
        },
      ),
      builder: (context, vm) => DevicesView(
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
