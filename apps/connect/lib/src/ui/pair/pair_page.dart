import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../data/services/environment.dart';
import '../connect_view_model.dart';
import '../scan/scan_page.dart';
import 'pair_view.dart';

/// The running pairing screen: makes an invitation as it opens, copies it to
/// the clipboard, opens the camera where there is one, and goes back once a
/// pairing has worked.
class PairPage extends StatefulWidget {
  const PairPage({required this.viewModel, this.window = const FramedWindow(), super.key});

  static Route<void> route(ConnectViewModel viewModel, AppWindow window) => KPageRoute<void>(
    builder: (_) => PairPage(viewModel: viewModel, window: window),
  );

  final ConnectViewModel viewModel;
  final AppWindow window;

  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.invite();
  }

  Future<void> _copy(String ticket) async {
    await Clipboard.setData(ClipboardData(text: ticket));
    if (mounted) showKToast(context, const KToast(message: 'Copied'));
  }

  Future<void> _pair(String ticket) async {
    if (await widget.viewModel.pairWith(ticket) && mounted) Navigator.of(context).maybePop();
  }

  Future<void> _scan(Scanner scanner) async {
    final ticket = await Navigator.of(context).push(ScanPage.route(scanner, widget.window));
    if (ticket != null && mounted) await _pair(ticket);
  }

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    final scanner = widget.viewModel.environment.scanner;
    return ViewModelScope.value(
      value: widget.viewModel,
      builder: (context, vm) => PairView(
        state: vm.pair,
        onBack: () => Navigator.of(context).maybePop(),
        onCopy: _copy,
        onPair: _pair,
        onScan: scanner == null ? null : () => _scan(scanner),
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
