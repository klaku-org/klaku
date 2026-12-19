import 'dart:typed_data';

import 'oklch.dart';
import 'scheme.dart';

/// The swatch closest to an image's color, from its pixels (4 bytes each: red,
/// green, blue, alpha, not premultiplied). Used to color an app's tile after
/// its icon while keeping it one of the swatches, so a home screen of tiles
/// stays one family.
///
/// If enough of the visible pixels are colored (15%), their most common hue
/// picks the nearest swatch. Otherwise the icon is black, white or grey, and
/// gets [KSwatchName.graphite] if mostly dark, or [KSwatchName.stone] if not. A
/// fully transparent image gets stone.
KSwatchName swatchOfPixels(Uint8List rgba) {
  final pixels = rgba.length ~/ 4;
  // A few thousand pixels are as telling as all of them.
  final step = pixels <= 4096 ? 1 : (pixels / 4096).ceil();
  final counts = <KSwatchName, int>{};
  var shown = 0, dark = 0;
  for (var i = 0; i < pixels; i += step) {
    final at = i * 4;
    if (rgba[at + 3] < 128) continue;
    shown++;
    final colour = Rgb(0xFF000000 | rgba[at] << 16 | rgba[at + 1] << 8 | rgba[at + 2]).oklch;
    if (colour.c < _grey) {
      if (colour.l < 0.5) dark++;
      continue;
    }
    final swatch = _nearest(colour.h);
    counts[swatch] = (counts[swatch] ?? 0) + 1;
  }
  final colouredCount = counts.values.fold(0, (a, b) => a + b);
  if (shown > 0 && colouredCount >= shown * _coloured) {
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
  return dark * 2 > shown && shown > 0 ? KSwatchName.graphite : KSwatchName.stone;
}

/// The fraction of visible pixels that must be colored for color to decide: a
/// colored glyph on a white background still counts as the icon's color.
const _coloured = 0.15;

/// The chroma below which a pixel counts as grey.
const _grey = 0.05;

/// The swatches with a distinct hue (not grey).
final _hued = [
  for (final MapEntry(key: name, value: hue) in KHues.swatches.entries)
    if (hue.solid.$1 >= _grey) (name, hue.hue),
];

KSwatchName _nearest(double hue) {
  double apart(double a, double b) {
    final d = (a - b).abs() % 360;
    return d > 180 ? 360 - d : d;
  }

  return _hued.reduce((a, b) => apart(hue, b.$2) < apart(hue, a.$2) ? b : a).$1;
}
