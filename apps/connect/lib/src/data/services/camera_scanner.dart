import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// The phone's camera, reading QR codes through `mobile_scanner`: Android's
/// `ConnectEnvironment.scanner`.
Widget cameraScanner({required ValueChanged<String> onCode, required ValueChanged<String> onError}) =>
    _CameraScanner(onCode: onCode, onError: onError);

class _CameraScanner extends StatefulWidget {
  const _CameraScanner({required this.onCode, required this.onError});

  final ValueChanged<String> onCode;
  final ValueChanged<String> onError;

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
    if (_controller.value.error case final error?) widget.onError(_message(error));
  }

  static String _message(MobileScannerException error) => switch (error.errorCode) {
    MobileScannerErrorCode.permissionDenied =>
      'Klaku Connect may not use the camera. Allow it in the phone’s settings, or paste the invitation.',
    MobileScannerErrorCode.unsupported => 'This device has no camera to scan with. Paste the invitation.',
    _ => 'The camera did not start. Paste the invitation instead.',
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
