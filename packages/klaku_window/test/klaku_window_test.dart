import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

void main() {
  // The widgets run on the web too, which compiles `dart:ffi` only to fail;
  // the GTK calls stay behind `gtk.dart` and `app_window_native.dart`.
  test('the widgets import no platform', () {
    final offenders = [
      for (final file in Directory(
        'lib/src',
      ).listSync().whereType<File>().where((f) => !f.path.endsWith('gtk.dart') && !f.path.endsWith('_native.dart')))
        for (final line in file.readAsLinesSync())
          if (line.startsWith('import ') && ["'dart:io'", "'dart:ffi'", 'package:ffi/'].any(line.contains))
            '${file.path}: $line',
    ];
    expect(offenders, isEmpty);
  });

  Widget app(Widget child) => KApp(home: KPage(child: child));

  testWidgets('a window title moves the window from its band and closes last', (tester) async {
    var drags = 0, closes = 0;
    await tester.pumpWidget(
      app(
        Column(
          children: [
            WindowTitle(
              title: 'calculator',
              actions: [KIconButton(icon: KIcons.copy, tooltip: 'Copy', onPressed: () {})],
              onDragStart: () => drags++,
              onClose: () => closes++,
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('calculator'));
    expect(drags, 1);

    final buttons = tester.widgetList<KIconButton>(find.byType(KIconButton)).toList();
    expect(buttons.last.tooltip, 'Close');
    await tester.tap(find.byWidget(buttons.last));
    expect(closes, 1);
    expect(drags, 1, reason: 'a button is pressed alone, not dragged by');
  });

  testWidgets('a window title alone has no close', (tester) async {
    await tester.pumpWidget(app(const Column(children: [WindowTitle(title: 'calculator')])));
    expect(find.byType(KIconButton), findsNothing);
  });

  testWidgets('a resize frame starts a resize from the edge pressed', (tester) async {
    final edges = <WindowEdge>[];
    tester.view.physicalSize = const Size(300, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(ResizeFrame(enabled: true, onResize: edges.add, child: const SizedBox.expand())));

    await tester.tapAt(const Offset(299, 150));
    await tester.tapAt(const Offset(299, 299));
    await tester.tapAt(const Offset(150, 150));
    expect(edges, [WindowEdge.east, WindowEdge.southEast]);
  });
}
