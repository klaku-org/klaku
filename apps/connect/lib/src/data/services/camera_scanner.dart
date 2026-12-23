import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/camera.dart';

/// The phone's camera, reading QR codes through `mobile_scanner`: Android's
/// `ConnectEnvironment.scanner`.
Widget cameraScanner({required ValueChanged<String> onCode, required ValueChanged<CameraProblem> onError}) =>
    _CameraScanner(onCode: onCode, onError: onError);

class _CameraScanner extends StatefulWidget {
  const _CameraScanner({required this.onCode, required this.onError});

  final ValueChanged<String> onCode;
  final ValueChanged<CameraProblem> onError;

  @override
  State<_CameraScanner> createState() => _CameraScannerState();
}

class _CameraScannerState extends State<_CameraScanner> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_reportError);
  }

  @override
  void dispose() {
    _controller.removeListener(_reportError);
    _controller.dispose();
    super.dispose();
  }

  /// Reports a camera that cannot start from the controller rather than from
  /// the preview's error builder, which runs during a build.
  void _reportError() {
    if (_controller.value.error case final error?) widget.onError(_problem(error));
  }

  static CameraProblem _problem(MobileScannerException error) => switch (error.errorCode) {
    MobileScannerErrorCode.permissionDenied => CameraProblem.denied,
    MobileScannerErrorCode.unsupported => CameraProblem.unsupported,
    _ => CameraProblem.failed,
  };

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    onDetect: (capture) {
      for (final barcode in capture.barcodes) {
        if (barcode.rawValue case final text?) widget.onCode(text);
      }
    },
    errorBuilder: (_, _) => const SizedBox.shrink(),
  );
}
