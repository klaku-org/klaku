import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/ui/access/storage_access_view.dart';
import 'package:klaku_files/src/ui/folder/folder_page.dart';
import 'package:klaku_notes/views.dart' show NoteView;
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  Future<FilesEnvironment> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final environment = await tester.runAsync(FilesEnvironment.sample) as FilesEnvironment;
    // The phone's files open over home, as a page from its foot.
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: const SizedBox.expand(key: Key('home')),
      ),
    );
    Navigator.of(tester.element(find.byKey(const Key('home')))).push(FolderPage.route(environment, environment.home));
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
    expect(find.bySemanticsIdentifier('back'), findsOneWidget, reason: 'back to the folder above, on the top line');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Groceries.md'), findsOneWidget, reason: 'back on the desktop');
  });

  testWidgets('a note opens as a page over the folder, its back button and Back both close it', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('entry.Groceries.md'));
    await tester.pumpAndSettle();
    expect(find.byType(NoteView), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(NoteView), matching: find.bySemanticsIdentifier('back')));
    await tester.pumpAndSettle();
    expect(find.byType(NoteView), findsNothing);
    expect(find.text('Groceries.md'), findsOneWidget, reason: 'back on the desktop');

    await tester.tap(find.bySemanticsIdentifier('entry.Groceries.md'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NoteView), findsNothing);
    expect(find.text('Groceries.md'), findsOneWidget);
  });

  testWidgets('back on the top line goes to the folder above', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('entry.Trips'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('back'));
    await tester.pumpAndSettle();
    expect(find.text('Groceries.md'), findsOneWidget, reason: 'back on the desktop');
    expect(
      find.byType(FolderPage, skipOffstage: false),
      findsNWidgets(2),
      reason: 'the storage, and the desktop over it',
    );
  });

  testWidgets('a tile held and let go on a folder\'s tile moves into it', (tester) async {
    final environment = await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Desktop'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiles'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.bySemanticsIdentifier('entry.Groceries.md')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(find.bySemanticsIdentifier('entry.Trips')));
    await tester.pump(KTileBoard.settle);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync(() => environment.files.fs.file('${environment.home}/Desktop/Trips/Groceries.md').exists()),
      isTrue,
    );
    expect(find.text('Groceries.md moved to Trips'), findsOneWidget);
  });

  testWidgets('usable by an agent, and so is the ask for storage', (tester) async {
    await show(tester);
    await expectAgentReady(tester);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        home: StorageAccessView(onAllow: () {}),
      ),
    );
    await expectAgentReady(tester);
  });
}
