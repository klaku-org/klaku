import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_connect_app/src/ui/connect_view_model.dart';
import 'package:klaku_connect_app/src/ui/devices/devices_page.dart';

import 'fake_connect.dart';

/// A paired device's page: pinging it, and forgetting it, from either side.
void main() {
  Future<FakeConnect> openLaptop(WidgetTester tester) async {
    final connect = FakeConnect(paired: [laptop, desktop]);
    final vm = ConnectViewModel(fakeEnvironment(connect));
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: DevicesPage(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('laptop'));
    await tester.pumpAndSettle();
    return connect;
  }

  testWidgets('pinging says how it went', (tester) async {
    await openLaptop(tester);
    await tester.tap(find.bySemanticsIdentifier('ping'));
    await tester.pumpAndSettle();
    expect(find.text('Online · 4.5 ms, direct'), findsOneWidget);
  });

  testWidgets('forgetting, once confirmed, goes back to the devices without it', (tester) async {
    await openLaptop(tester);
    await tester.tap(find.bySemanticsIdentifier('forget'));
    await tester.pumpAndSettle();
    expect(find.text('Forget laptop?'), findsOneWidget);
    await tester.tap(find.text('Forget').last);
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('pair'), findsOneWidget);
    expect(find.text('laptop'), findsNothing);
    expect(find.text('desktop'), findsOneWidget);
  });

  testWidgets('cancelling keeps the device', (tester) async {
    await openLaptop(tester);
    await tester.tap(find.bySemanticsIdentifier('forget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('forget'), findsOneWidget);
  });

  testWidgets('a device that forgets this one goes, saying so', (tester) async {
    final connect = await openLaptop(tester);
    connect.forgottenBy(laptop);
    await tester.pumpAndSettle();
    expect(find.text('laptop forgot this device'), findsOneWidget);
    expect(find.bySemanticsIdentifier('pair'), findsOneWidget);
    expect(find.text('laptop'), findsNothing);
  });
}
