import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_ui/testing.dart';

void main() {
  setUpAll(loadKlakuFonts);

  const style = TextStyle(fontFamily: 'Hanken Grotesk', package: 'klaku_ui', fontSize: 15);
  const name = 'Letter to the council about the allotment.odt';

  test('a name that fits is shown whole', () {
    expect(KMiddleText.fit(name, 10000, style: style), name);
  });

  test('a long one keeps its start and its extension, cut in the middle', () {
    final shown = KMiddleText.fit(name, 160, style: style);
    expect(shown, contains('…'));
    expect(shown, startsWith('Letter'));
    expect(shown, endsWith('.odt'));
    expect(shown.length, lessThan(name.length));
  });

  test('a name with no extension keeps a little of its end', () {
    final shown = KMiddleText.fit('Photos from the summer in Lisbon', 120, style: style);
    expect(shown, contains('…'));
    expect(shown, startsWith('Photos'));
    expect(shown.endsWith('bon') || shown.endsWith('on'), isTrue, reason: shown);
  });

  testWidgets('a screen reader hears the whole name', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        home: Center(child: SizedBox(width: 120, child: KMiddleText(name))),
      ),
    );
    expect(find.bySemanticsLabel(name), findsOneWidget);
    semantics.dispose();
  });
}
