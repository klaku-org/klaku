import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect_app/src/data/services/environment.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_page.dart';

import 'fake_connect.dart';

/// Pairing by scanning the other device's code.
void main() {
  Future<FakeConnect> scanWith(WidgetTester tester, Scanner? scanner) async {
    final connect = FakeConnect();
    final vm = ConnectViewModel(fakeEnvironment(connect, scanner: scanner));
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DevicesPage(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('pair'));
    await tester.pumpAndSettle();
    if (scanner != null) {
      await tester.ensureVisible(find.bySemanticsIdentifier('scan'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('scan'));
      await tester.pumpAndSettle();
    }
    return connect;
  }

  testWidgets('an invitation scanned pairs, and pairing goes back to the devices', (tester) async {
    final connect = await scanWith(tester, fakeScanner(codes: [goodTicket]));
    expect(connect.pairedWith, [goodTicket]);
    expect(find.bySemanticsIdentifier('pair'), findsOneWidget);
  });

  testWidgets('codes that are not invitations are passed over', (tester) async {
    final connect = await scanWith(tester, fakeScanner(codes: ['https://example.org', 'hello', goodTicket]));
    expect(connect.pairedWith, [goodTicket]);
  });

  testWidgets('a camera seen twice pairs once', (tester) async {
    final connect = await scanWith(tester, fakeScanner(codes: [goodTicket, goodTicket]));
    expect(connect.pairedWith, [goodTicket]);
  });

  testWidgets('with no camera, there is nothing to scan with', (tester) async {
    await scanWith(tester, null);
    expect(find.bySemanticsIdentifier('scan'), findsNothing);
  });
}
