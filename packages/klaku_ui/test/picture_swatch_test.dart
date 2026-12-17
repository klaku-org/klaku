import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_ui/src/tokens/picture.dart';

/// A picture 10 pixels square: [ground] with [mark] over the first [marked]
/// of its pixels; clear where [ground] is null.
Uint8List pixels({int? ground, int? mark, int marked = 0}) {
  final bytes = Uint8List(100 * 4);
  for (var i = 0; i < 100; i++) {
    final argb = i < marked ? mark : ground;
    if (argb == null) continue;
    bytes.setAll(i * 4, [argb >> 16 & 0xFF, argb >> 8 & 0xFF, argb & 0xFF, 0xFF]);
  }
  return bytes;
}

void main() {
  test('an icon of one colour takes the swatch nearest its hue', () {
    expect(swatchOfPixels(pixels(ground: 0xD93025)), KSwatchName.rose); // red
    expect(swatchOfPixels(pixels(ground: 0xF4B400)), KSwatchName.butter); // amber
    expect(swatchOfPixels(pixels(ground: 0x0F9D58)), KSwatchName.sage); // green
    expect(swatchOfPixels(pixels(ground: 0x1A73E8)), KSwatchName.sky); // blue
    expect(swatchOfPixels(pixels(ground: 0x7E57C2)), KSwatchName.lilac); // purple
  });

  test('a glyph in colour on white is the colour; too little of it is not', () {
    expect(swatchOfPixels(pixels(ground: 0xFFFFFF, mark: 0x1A73E8, marked: 20)), KSwatchName.sky);
    expect(swatchOfPixels(pixels(ground: 0xFFFFFF, mark: 0x1A73E8, marked: 5)), KSwatchName.stone);
  });

  test('black, white and grey: graphite where mostly dark, else stone; nothing showing is stone', () {
    expect(swatchOfPixels(pixels(ground: 0x111111, mark: 0xFFFFFF, marked: 30)), KSwatchName.graphite);
    expect(swatchOfPixels(pixels(ground: 0xEEEEEE, mark: 0x111111, marked: 30)), KSwatchName.stone);
    expect(swatchOfPixels(pixels()), KSwatchName.stone);
  });

  testWidgets('a picture is drawn once to find its swatch, and kept', (tester) async {
    final picture = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = const Color(0xFF0F9D58));
      final image = await recorder.endRecording().toImage(8, 8);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      return MemoryImage(png!.buffer.asUint8List());
    });
    expect(KPictureSwatch.known(picture!), isNull);
    expect(await tester.runAsync(() => KPictureSwatch.of(picture)), KSwatchName.sage);
    expect(KPictureSwatch.known(picture), KSwatchName.sage);
  });
}
