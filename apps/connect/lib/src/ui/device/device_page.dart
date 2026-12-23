import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../connect_view_model.dart';
import 'device_view.dart';

/// The running page of one paired device: pings it, asks before forgetting
/// it, and goes back once it is no longer paired, whichever device forgot.
class DevicePage extends StatefulWidget {
  const DevicePage({required this.viewModel, required this.id, this.window = const FramedWindow(), super.key});

  static Route<void> route(ConnectViewModel viewModel, String id, AppWindow window) => KPageRoute<void>(
    builder: (_) => DevicePage(viewModel: viewModel, id: id, window: window),
  );

  final ConnectViewModel viewModel;

  /// The device's id, in hex.
  final String id;
  final AppWindow window;

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  bool _leaving = false;

  Future<void> _forget(String name) async {
    final confirmed = await showKConfirm(
      context,
      title: 'Forget $name?',
      message: 'It forgets this device too. Pairing again takes a new invitation.',
      confirmLabel: 'Forget',
      danger: true,
    );
    if (confirmed) await widget.viewModel.forget(widget.id);
  }

  /// Goes back once, after this frame, when the device is gone.
  void _leave() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    return ViewModelScope.value(
      value: widget.viewModel,
      builder: (context, vm) {
        final device = vm.device(widget.id);
        if (device == null) {
          _leave();
          return const KPage(child: SizedBox.expand());
        }
        return DeviceView(
          device: device,
          onBack: () => Navigator.of(context).maybePop(),
          onPing: () => vm.ping(widget.id),
          onForget: () => _forget(device.name),
          onClose: frameless ? window.close : null,
          onBeginMove: frameless ? window.beginMove : null,
          onBeginResize: frameless ? window.beginResize : null,
        );
      },
    );
  }
}
