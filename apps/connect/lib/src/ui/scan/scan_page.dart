import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../data/services/environment.dart';
import '../../domain/camera.dart';
import 'scan_view.dart';

/// The running scanning screen: goes back with the first invitation the
/// camera reads, passing over any other QR code.
class ScanPage extends StatefulWidget {
  const ScanPage({required this.scanner, this.window = const FramedWindow(), super.key});

  /// The screen as a route, which answers the invitation read, or null when
  /// left without one.
  static Route<String> route(Scanner scanner, AppWindow window) => KPageRoute<String>(
    builder: (_) => ScanPage(scanner: scanner, window: window),
  );

  final Scanner scanner;
  final AppWindow window;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  CameraProblem? _error;
  bool _read = false;

  /// An invitation is upper-case base32 without padding; anything else in
  /// view is someone else's code.
  static final _invitation = RegExp(r'^[A-Z2-7]{32,}$');

  void _onCode(String text) {
    final code = text.trim();
    if (_read || !_invitation.hasMatch(code)) return;
    _read = true;
    Navigator.of(context).pop(code);
  }

  void _onError(CameraProblem problem) {
    if (mounted && problem != _error) setState(() => _error = problem);
  }

  @override
  Widget build(BuildContext context) {
    final window = widget.window;
    final frameless = window.frameless;
    return ScanView(
      camera: widget.scanner(onCode: _onCode, onError: _onError),
      error: _error,
      onBack: () => Navigator.of(context).maybePop(),
      onClose: frameless ? window.close : null,
      onBeginMove: frameless ? window.beginMove : null,
      onBeginResize: frameless ? window.beginResize : null,
    );
  }
}
