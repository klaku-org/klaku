import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';

void main() {
  /// The PNG's width and height, read from its header.
  (int, int) sizeOf(Uint8List png) {
    final header = ByteData.sublistView(png, 16, 24);
    return (header.getUint32(0), header.getUint32(4));
  }

  testWidgets('each window, a PNG at its own size', (tester) async {
    tester.view.physicalSize = const Size(600, 400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ColoredBox(color: Color(0xFF336699)));

    final shots = (await tester.runAsync(Screenshots.windows))!;
    final shot = shots.single;
    expect(shot['window'], tester.view.viewId);
    final png = base64Decode(shot['png']! as String);
    expect(png.sublist(1, 4), utf8.encode('PNG'));
    expect(sizeOf(png), (600, 400));
    expect((shot['width'], shot['height']), (600, 400));
  });

  testWidgets('a big window, made smaller', (tester) async {
    tester.view.physicalSize = const Size(1080, 2160);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ColoredBox(color: Color(0xFF336699)));

    final shot = (await tester.runAsync(() => Screenshots.windows(longest: 800)))!.single;
    expect(sizeOf(base64Decode(shot['png']! as String)), (400, 800));
  });

  testWidgets('a series, a picture each beat, its time on each', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ColoredBox(color: Color(0xFF336699)));

    final shots = (await tester.runAsync(
      () => Screenshots.series(every: const Duration(milliseconds: 60), during: const Duration(milliseconds: 130)),
    ))!;
    final times = [for (final shot in shots) shot['t']! as int];
    // However slow a picture, never two in one beat, and never past the end.
    expect(times.length, inInclusiveRange(2, 3));
    expect(times.first, lessThan(60));
    for (var i = 1; i < times.length; i++) {
      expect(times[i], greaterThanOrEqualTo(60 * i));
    }
    expect(times.last, lessThanOrEqualTo(130));
    expect(sizeOf(base64Decode(shots.first['png']! as String)), (800, 500));
  });

  testWidgets('a series stops at its most', (tester) async {
    await tester.pumpWidget(const ColoredBox(color: Color(0xFF336699)));
    final shots = (await tester.runAsync(
      () => Screenshots.series(every: Duration.zero, during: const Duration(seconds: 5), most: 3),
    ))!;
    expect(shots, hasLength(3));
  });
}
