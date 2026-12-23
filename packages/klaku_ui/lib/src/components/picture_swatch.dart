import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../tokens/picture.dart';
import '../tokens/scheme.dart';

/// The swatch closest to an image's color, used to color an app's tile after
/// its icon ([KAppTile] without a swatch). Computed once per image from its
/// pixels, and cached.
///
/// {@category Tiles}
abstract final class KPictureSwatch {
  static final _known = <ImageProvider, KSwatchName>{};
  static final _asked = <ImageProvider, Future<KSwatchName?>>{};

  /// [picture]'s swatch, if already computed.
  static KSwatchName? known(ImageProvider picture) => _known[picture];

  /// Computes [picture]'s swatch. Returns null if the image can't be decoded.
  static Future<KSwatchName?> of(ImageProvider picture) {
    // Pictures come and go (a phone's apps read again); a home's worth is
    // kept.
    if (_asked.length > 512) {
      _asked.clear();
      _known.clear();
    }
    return _asked[picture] ??= _work(picture);
  }

  static Future<KSwatchName?> _work(ImageProvider picture) async {
    final drawn = Completer<ui.Image?>();
    final stream = picture.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!drawn.isCompleted) drawn.complete(info.image.clone());
        info.dispose();
        stream.removeListener(listener);
      },
      onError: (_, _) {
        if (!drawn.isCompleted) drawn.complete(null);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    final image = await drawn.future;
    if (image == null) return null;
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      if (bytes == null) return null;
      return _known[picture] = swatchOfPixels(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
    } finally {
      image.dispose();
    }
  }
}

/// Calls [builder] with the swatch closest to [picture]'s color, using
/// [fallback] until it's known, or if there's no picture.
///
/// {@category Tiles}
class KPictureSwatchBuilder extends StatefulWidget {
  const KPictureSwatchBuilder({
    required this.picture,
    required this.builder,
    this.fallback = KSwatchName.stone,
    super.key,
  });

  final ImageProvider? picture;
  final KSwatchName fallback;
  final Widget Function(BuildContext context, KSwatchName swatch) builder;

  @override
  State<KPictureSwatchBuilder> createState() => _KPictureSwatchBuilderState();
}

class _KPictureSwatchBuilderState extends State<KPictureSwatchBuilder> {
  KSwatchName? _swatch;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(KPictureSwatchBuilder old) {
    super.didUpdateWidget(old);
    if (old.picture != widget.picture) _ask();
  }

  void _ask() {
    final picture = widget.picture;
    _swatch = picture == null ? null : KPictureSwatch.known(picture);
    if (picture == null || _swatch != null) return;
    KPictureSwatch.of(picture).then((swatch) {
      if (mounted && widget.picture == picture && swatch != null) setState(() => _swatch = swatch);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _swatch ?? widget.fallback);
}
