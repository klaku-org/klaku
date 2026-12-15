import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  const names = ['Home', 'Documents', 'Desktop', 'Trips', 'Lisbon'];

  Future<List<String>> pump(WidgetTester tester, double width) async {
    final went = <String>[];
    await tester.pumpWidget(KApp(
      density: KDensity.compact,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: KTrail(crumbs: [for (final n in names) KCrumb(label: n, onPressed: () => went.add(n))])),
      ),
    ));
    return went;
  }

  testWidgets('a trail that fits shows every step', (tester) async {
    await pump(tester, 800);
    for (final n in names) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Places in between'), findsNothing);
  });

  testWidgets('too long, it keeps its first and its last, and the rest are a menu', (tester) async {
    final went = await pump(tester, 240);
    expect(find.text('Home'), findsOneWidget, reason: 'the first stays');
    expect(find.text('Lisbon'), findsOneWidget, reason: 'the nearest stays');
    expect(find.text('Documents'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Places in between'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(went, ['Documents']);
  });

  testWidgets('narrower still, the first goes into the menu too', (tester) async {
    await pump(tester, 130);
    expect(find.text('Lisbon'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });
}
