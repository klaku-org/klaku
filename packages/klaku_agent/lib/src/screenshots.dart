import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// The app as it is drawn, for an agent: each window a PNG. The tree says
/// what is there; a picture is the only way to see how it looks.
abstract final class Screenshots {
  /// Every window as last drawn, its longest side no more than [longest]
  /// pixels (a phone's window is twice that, and an agent reads no finer).
  static Future<List<Map<String, Object?>>> windows({int longest = 1600}) async => [
        for (final view in RendererBinding.instance.renderViews)
          // The window's root layer, which a paint never replaces; protected
          // for painting, read here only to draw it again into a picture.
          // ignore: invalid_use_of_protected_member
          if (view.layer case final OffsetLayer layer) await _shot(view, layer, longest),
      ];

  static Future<Map<String, Object?>> _shot(RenderView view, OffsetLayer layer, int longest) async {
    // In the window's own pixels, which the root layer scales to.
    final bounds = view.paintBounds;
    final image = await layer.toImage(bounds, pixelRatio: math.min(1, longest / bounds.longestSide));
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return {
        'window': view.flutterView.viewId,
        'width': image.width,
        'height': image.height,
        'png': base64Encode(png!.buffer.asUint8List()),
      };
    } finally {
      image.dispose();
    }
  }
}
