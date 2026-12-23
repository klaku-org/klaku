import 'package:flutter/widgets.dart';
import 'package:qr/qr.dart';

import '../foundation/colors.dart';

/// [data] as a QR code, square, filling the width it is given.
///
/// Always dark modules on the light page, whatever the scheme: not every
/// camera reads a code drawn light on dark. A quiet zone of four modules,
/// which readers need, is part of what it draws.
///
/// {@category Content}
class KQrCode extends StatelessWidget {
  const KQrCode({required this.data, this.semanticLabel, super.key});

  final String data;

  /// What a screen reader says in place of the code.
  final String? semanticLabel;

  /// The modules left blank round the code.
  static const quietZone = 4;

  @override
  Widget build(BuildContext context) {
    final image = QrImage(QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M));
    return Semantics(
      label: semanticLabel,
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: _QrPainter(image, KColors.light.ink, KColors.light.background)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image, this.ink, this.paper);

  final QrImage image;
  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);
    final modules = image.moduleCount + 2 * KQrCode.quietZone;
    // Whole pixels a module where there is room, so no seam shows between
    // neighbours; the code is centred in what is left over.
    final side = size.shortestSide / modules >= 1
        ? (size.shortestSide / modules).floorToDouble()
        : size.shortestSide / modules;
    final origin = Offset(
      (size.width - side * modules) / 2 + side * KQrCode.quietZone,
      (size.height - side * modules) / 2 + side * KQrCode.quietZone,
    );
    final path = Path();
    for (var y = 0; y < image.moduleCount; y++) {
      for (var x = 0; x < image.moduleCount; x++) {
        if (image.isDark(y, x)) path.addRect(origin + Offset(x * side, y * side) & Size.square(side));
      }
    }
    canvas.drawPath(path, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image || old.ink != ink || old.paper != paper;
}
