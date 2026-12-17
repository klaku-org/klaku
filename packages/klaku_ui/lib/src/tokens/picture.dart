import 'dart:typed_data';

import 'oklch.dart';
import 'scheme.dart';

/// The swatch nearest a picture's colour, from its pixels, four bytes each
/// (red, green, blue, alpha, not premultiplied): an app's tile coloured as
/// its icon is, in one of the swatches, so a start screen of them stays one
/// family.
///
/// What is coloured decides, where there is enough of it to be the icon's
/// colour (15% of what shows): its commonest hue, taken to the
/// nearest swatch's. Otherwise the icon is black, white or grey, and its
/// tile [KSwatchName.graphite] where it is mostly dark, else
/// [KSwatchName.stone]. Nothing showing is stone.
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

/// How much of what shows must be coloured for the colour to decide: a
/// glyph in colour on a white ground is still the icon's colour.
const _coloured = 0.15;

/// Chroma under which a pixel counts as grey.
const _grey = 0.05;

/// The swatches with a hue of their own, and not grey.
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
