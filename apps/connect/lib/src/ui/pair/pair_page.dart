import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../connect_view_model.dart';
import 'pair_view.dart';

/// The running pairing screen: makes an invitation as it opens, copies it to
/// the clipboard, and goes back once a pairing has worked.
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

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) => PairView(
        state: widget.viewModel.pair,
        onBack: () => Navigator.of(context).maybePop(),
        onCopy: _copy,
        onPair: _pair,
        onClose: frameless ? window.close : null,
        onBeginMove: frameless ? window.beginMove : null,
        onBeginResize: frameless ? window.beginResize : null,
      ),
    );
  }
}
