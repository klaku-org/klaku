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

  /// Every window again and again, for what moves (a page opening, a list
  /// scrolling): a picture each [every] for [during], the first at once,
  /// each with `t`, the milliseconds since the first. Smaller than one
  /// picture, at [longest], and no more than [most] times, since an agent
  /// reads every one.
  static Future<List<Map<String, Object?>>> series({
    required Duration every,
    required Duration during,
    int longest = 800,
    int most = 40,
  }) async {
    final clock = Stopwatch()..start();
    final shots = <Map<String, Object?>>[];
    for (var n = 0; n < most && clock.elapsed <= during; n++) {
      final t = clock.elapsedMilliseconds;
      for (final shot in await windows(longest: longest)) {
        shots.add({...shot, 't': t});
      }
      // Kept to the beat, however long a picture took. A timer may fire a
      // little before the stopwatch reaches the beat, so it is waited for
      // again until it has.
      final beat = every * (n + 1);
      while (clock.elapsed < beat) {
        await Future<void>.delayed(beat - clock.elapsed);
      }
    }
    return shots;
  }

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
