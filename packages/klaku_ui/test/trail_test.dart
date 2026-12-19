import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  const names = ['Home', 'Documents', 'Desktop', 'Trips', 'Lisbon'];

  Future<List<String>> pump(WidgetTester tester, double width) async {
    final went = <String>[];
    await tester.pumpWidget(
      KApp(
        density: KDensity.compact,
        home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: KTrail(
              crumbs: [for (final n in names) KCrumb(label: n, onPressed: () => went.add(n))],
            ),
          ),
        ),
      ),
    );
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

  Future<void> pumpHere(WidgetTester tester, double width, {List<String> above = names}) => tester.pumpWidget(
    KApp(
      density: KDensity.compact,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: KTrail(
            here: 'Porto',
            crumbs: [for (final n in above) KCrumb(label: n, onPressed: () {})],
          ),
        ),
      ),
    ),
  );

  testWidgets('a trail can end in the place itself, words and not a button', (tester) async {
    await pumpHere(tester, 800);
    expect(find.text('Porto'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Porto')).dx,
      greaterThan(tester.getTopLeft(find.text('Lisbon')).dx),
      reason: 'after the steps',
    );
    final semantics = tester.getSemantics(find.text('Porto'));
    expect(semantics.flagsCollection.isButton, isFalse);
  });

  testWidgets('the place itself is never folded away', (tester) async {
    await pumpHere(tester, 240);
    expect(find.text('Porto'), findsOneWidget);
    expect(find.bySemanticsLabel('Places in between'), findsOneWidget, reason: 'the steps give way to it');
  });

  testWidgets('a place at the top has a trail of itself alone', (tester) async {
    await pumpHere(tester, 400, above: const []);
    expect(find.text('Porto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
