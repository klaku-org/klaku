import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_launcher/src/ui/home/home_page.dart';
import 'package:klaku_launcher/src/ui/home/home_view_model.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

void main() {
  late Fixture f;
  late HomeViewModel vm;

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    f = Fixture();
    vm = f.viewModel;
    await vm.load();
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: HomePage(viewModel: vm)));
  }

  testWidgets('start shows the pinned apps as tiles; a tile opens its app', (tester) async {
    await pumpHome(tester);
    expect(find.byType(KAppTile), findsNWidgets(vm.tiles.length));
    await tester.tap(find.widgetWithText(KAppTile, 'Phone'));
    expect(f.source.opened.single.label, 'Phone');
  });

  testWidgets('apps lists every app; a search narrows it and Enter opens the first', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('all apps →'));
    await tester.pumpAndSettle();
    expect(find.text('Browser'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'term');
    await tester.pump();
    expect(find.widgetWithText(KListRow, 'Terminal'), findsOneWidget);
    expect(find.widgetWithText(KListRow, 'Browser'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(f.source.opened.single.label, 'Terminal');
  });

  testWidgets('a right click on an app pins it to start', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('all apps →'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'term');
    await tester.pump();
    await tester.tap(find.widgetWithText(KListRow, 'Terminal'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin to start'));
    await tester.pumpAndSettle();
    expect(vm.tiles.last.$2.label, 'Terminal');
  });

  testWidgets('search at the foot of start goes to apps with the field ready; back comes to start', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(KListRow, 'Browser'), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('all apps →'), findsOneWidget);
  });

  testWidgets('Home pressed on apps comes back to start', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('all apps →'));
    await tester.pumpAndSettle();
    expect(find.text('all apps →'), findsNothing);
    f.home.press();
    await tester.pumpAndSettle();
    expect(find.text('all apps →'), findsOneWidget);
  });

  testWidgets('a tile held arranges start, where a tap picks rather than opens; Back is done, and Home', (tester) async {
    await pumpHome(tester);
    await tester.longPress(find.widgetWithText(KAppTile, 'Phone'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Unpin'), findsOneWidget);
    await tester.tap(find.widgetWithText(KAppTile, 'Camera'));
    await tester.pumpAndSettle();
    expect(f.source.opened, isEmpty);
    expect(find.bySemanticsLabel('Unpin'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Unpin'), findsNothing);
    expect(find.text('all apps →'), findsOneWidget);

    await tester.longPress(find.widgetWithText(KAppTile, 'Phone'));
    await tester.pumpAndSettle();
    f.home.press();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Unpin'), findsNothing);
    await tester.tap(find.widgetWithText(KAppTile, 'Phone'));
    expect(f.source.opened.single.label, 'Phone');
  });

  testWidgets('"Arrange start" in a tile\'s menu arranges it, for the keyboard', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.widgetWithText(KAppTile, 'Camera'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arrange start'));
    await tester.pumpAndSettle();
    final before = vm.layoutFor(4).places['sample/camera']!;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(vm.layoutFor(4).places['sample/camera']!.row, before.row - 1);
  });
}
