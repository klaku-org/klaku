import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/ui/folder/folder_view_model.dart';
import 'package:klaku_files/src/ui/window/files_window_page.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  late FolderViewModel vm;

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    vm = FolderViewModel(await tester.runAsync(FilesEnvironment.sample) as FilesEnvironment);
    addTearDown(vm.dispose);
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.compact, home: FilesWindowPage(viewModel: vm)));
    await vm.start();
    await vm.go('/home/you/Desktop');
    await tester.pumpAndSettle();
  }

  Iterable<String> names() => vm.state.entries.map((e) => e.name);

  testWidgets('a folder is made from the add button, named in a dialog', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('add'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('add.folder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(KDialog), matching: find.byType(EditableText)), 'Recipes');
    await tester.tap(find.bySemanticsIdentifier('name.done'));
    await tester.pumpAndSettle();
    expect(names(), contains('Recipes'));
    expect(find.byType(KDialog), findsNothing);
  });

  testWidgets('a rename to a name in use says so and stays open', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Groceries.md'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('menu.rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(KDialog), matching: find.byType(EditableText)), 'Trips');
    await tester.tap(find.bySemanticsIdentifier('name.done'));
    await tester.pumpAndSettle();
    expect(find.text('Something called “Trips” is already here.'), findsOneWidget);
    await tester.enterText(find.descendant(of: find.byType(KDialog), matching: find.byType(EditableText)), 'Shopping.md');
    await tester.tap(find.bySemanticsIdentifier('name.done'));
    await tester.pumpAndSettle();
    expect(names(), contains('Shopping.md'));
  });

  testWidgets('moved to the trash, with a toast to undo it', (tester) async {
    await show(tester);
    await tester.tap(find.bySemanticsIdentifier('entry.Groceries.md'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('menu.trash'));
    await tester.pumpAndSettle();
    expect(names(), isNot(contains('Groceries.md')));
    expect(find.text('Groceries.md moved to the trash'), findsOneWidget);
    await tester.tap(find.text('undo'));
    await tester.pumpAndSettle();
    await vm.store.reload();
    expect(names(), contains('Groceries.md'));
  });

  testWidgets('usable by an agent', (tester) async {
    await show(tester);
    await expectAgentReady(tester);
  });
}
