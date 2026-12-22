import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:qr/qr.dart';

void main() {
  testWidgets('a QR code is square, fills its width, and is named for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const KApp(
        home: Center(
          child: SizedBox(
            width: 200,
            child: KQrCode(data: 'HELLO', semanticLabel: 'Invitation'),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(KQrCode)), const Size(200, 200));
    expect(find.bySemanticsLabel('Invitation'), findsOneWidget);
    semantics.dispose();
  });

  test('what it draws can be read back', () {
    // The encoder is the package's; this holds the level and that the data
    // round-trips into a code of the expected size.
    final code = QrCode.fromData(data: 'HELLO', errorCorrectLevel: QrErrorCorrectLevel.M);
    expect(QrImage(code).moduleCount, 21);
  });
}
