import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/klaku_agent.dart';

void main() {
  /// The PNG's size, from its header.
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
}
