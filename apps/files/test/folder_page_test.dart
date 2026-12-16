import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/ui/access/storage_access_view.dart';
import 'package:klaku_files/src/ui/folder/folder_page.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  Future<FilesEnvironment> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final environment = await tester.runAsync(FilesEnvironment.sample) as FilesEnvironment;
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: FolderPage(environment: environment, path: environment.home)));
    await tester.pumpAndSettle();
    return environment;
  }

  testWidgets('a folder opens as the next page, and back comes out of it', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('entry.Trips'));
    await tester.pumpAndSettle();
    expect(find.text('Packing.md'), findsOneWidget);
    expect(find.bySemanticsIdentifier('trail.Desktop'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Groceries.md'), findsOneWidget, reason: 'back on the desktop');
  });

  testWidgets('a step of the trail goes back to its page, past the ones between', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('entry.Trips'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('trail.Home'));
    await tester.pumpAndSettle();
    expect(find.text('Documents'), findsOneWidget);
    expect(Navigator.of(tester.element(find.text('Documents'))).canPop(), isFalse, reason: 'home is the first page again');
  });

  testWidgets('a tile held and let go on a folder\'s tile moves into it', (tester) async {
    final environment = await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('tiles'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.bySemanticsIdentifier('entry.Groceries.md')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(find.bySemanticsIdentifier('entry.Trips')));
    await tester.pump(KTileBoard.settle);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => environment.files.fs.file('${environment.home}/Desktop/Trips/Groceries.md').exists()), isTrue);
    expect(find.text('Groceries.md moved to Trips'), findsOneWidget);
  });

  testWidgets('usable by an agent, and so is the ask for storage', (tester) async {
    await show(tester);
    await expectAgentReady(tester);
    await tester.pumpWidget(KlakuApp(id: 'test', home: StorageAccessView(onAllow: () {})));
    await expectAgentReady(tester);
  });
}
