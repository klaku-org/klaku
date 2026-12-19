import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/views.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

/// Files as an agent or screen reader sees it: a folder as tiles and as a list,
/// an item's menu, a selection, the desktop as home, and a window, all usable
/// through their semantics.
void main() {
  Future<void> show(WidgetTester tester, Widget home, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: home));
  }

  FolderView folder(FolderState state) => FolderView(
    state: state,
    onOpen: (_) {},
    onGo: (_) {},
    onSearch: (_) {},
    onLook: (_) {},
    onArrange: (_) {},
    onAdd: (_, _) async {},
    onRename: (_) {},
    onMove: (_) {},
    onTrash: (_) {},
  );

  testWidgets('a folder, its menu, and things chosen', (tester) async {
    await show(tester, folder(trips()));
    await expectAgentReady(tester);

    await tester.tap(find.bySemanticsIdentifier('entry.Packing.md'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
    await tester.tap(find.bySemanticsIdentifier('menu.choose'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);

    await show(tester, folder(trips(look: FolderLook.list)));
    await expectAgentReady(tester);
  });

  testWidgets('the desktop as home', (tester) async {
    await show(
      tester,
      HomeView(
        state: home(),
        onOpen: (_) {},
        onLaunch: (_) {},
        onSearch: (_) {},
        onPin: (_) {},
        onArrange: (_) {},
        onResize: (_, _) {},
        onRecolour: (_, _) {},
        onRename: (_) {},
        onMove: (_) {},
        onTrash: (_) {},
        onAdd: (_, _) async {},
        onSettings: () {},
      ),
    );
    await expectAgentReady(tester);
    await tester.tap(find.bySemanticsIdentifier('apps'));
    await tester.pumpAndSettle();
    await expectAgentReady(tester);
  });

  testWidgets('home\'s settings', (tester) async {
    await show(tester, HomeSettingsView(transparency: true, onTransparency: (_) {}));
    await expectAgentReady(tester);
  });

  testWidgets('what can be added', (tester) async {
    await show(
      tester,
      AddHereView(folder: 'Documents/Desktop', onNote: () {}, onFolder: () {}, onApp: () {}, onFile: () {}),
    );
    await expectAgentReady(tester);
  });

  testWidgets('files in a window', (tester) async {
    for (final look in FolderLook.values) {
      await show(
        tester,
        FilesWindowView(
          folder: trips(look: look),
          places: places,
          onOpen: (_) {},
          onGo: (_) {},
          onSearch: (_) {},
          onLook: (_) {},
          onSort: (_, _) {},
          onTrash: (_) {},
          onEject: (_) {},
          onClose: () {},
        ),
        size: const Size(1024, 680),
      );
      await expectAgentReady(tester);
    }
  });

  testWidgets('a note edited in its tile', (tester) async {
    await show(
      tester,
      FilesWindowView(
        folder: trips(editing: 'Packing.md'),
        editor: packingNote(),
        places: places,
        onOpen: (_) {},
        onGo: (_) {},
        onSearch: (_) {},
        onLook: (_) {},
        onClose: () {},
      ),
      size: const Size(1024, 680),
    );
    await expectAgentReady(tester);
  });
}
