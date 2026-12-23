import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_files/src/l10n/generated/files_strings.dart';
import 'package:klaku_files/views.dart';
import 'package:klaku_ui/testing.dart';

import 'support.dart';

/// Goldens of every Files screen, light and dark, in `test/screens/`.
void main() {
  Future<void> show(WidgetTester tester, FolderState state) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: FolderView(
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
        ),
      ),
    );
  }

  testScreens('a folder as tiles, its menu, and things chosen', (tester, scheme) async {
    await show(tester, trips());
    await expectScreen(tester, 'folder_tiles', scheme);

    await tester.tap(find.bySemanticsIdentifier('file:Packing.md'), buttons: kSecondaryButton);
    await expectScreen(tester, 'folder_menu', scheme);
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('file:Tickets.pdf'));
    await expectScreen(tester, 'folder_chosen', scheme);
  });

  testScreens('a folder as a list, and one with nothing in it', (tester, scheme) async {
    await show(tester, trips(look: FolderLook.list));
    await expectScreen(tester, 'folder_list', scheme);

    await show(
      tester,
      const FolderState(
        name: 'Letters',
        trail: [Crumb(name: 'Desktop', path: 'Documents/Desktop')],
      ),
    );
    await expectScreen(tester, 'folder_empty', scheme);
  });

  testScreens('the desktop as home, and what can be added to it', (tester, scheme) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: HomeView(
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
      ),
    );
    await expectScreen(tester, 'home', scheme);

    await tester.tap(find.bySemanticsIdentifier('file:Messages.desktop'), buttons: kSecondaryButton);
    await expectScreen(tester, 'home_menu', scheme);
    await tester.tapAt(const Offset(360, 120));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(HomeView));
    unawaited(
      showKSheet<void>(
        context: context,
        title: 'add here',
        builder: (_) => AddHereView(folder: 'Documents/Desktop', onFolder: () {}, onApp: () {}, onFile: () {}),
      ),
    );
    await expectScreen(tester, 'add_here', scheme);
    await tester.tapAt(const Offset(195, 100));
    await tester.pumpAndSettle();

    unawaited(
      showKSheet<void>(
        context: context,
        title: 'settings',
        builder: (_) => HomeSettingsView(transparency: true, onTransparency: (_) {}),
      ),
    );
    await expectScreen(tester, 'home_settings', scheme);
    await tester.tapAt(const Offset(195, 100));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('apps'));
    await expectScreen(tester, 'home_apps', scheme);
  });

  testScreens('files in a window, as a table and as tiles, then in a medium window and a small one', (
    tester,
    scheme,
  ) async {
    tester.view.physicalSize = const Size(1024, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget window(FolderLook look) => KlakuApp(
      id: 'test',
      density: KDensity.compact,
      home: FilesWindowView(
        folder: trips(look: look),
        places: places,
        onOpen: (_) {},
        onGo: (_) {},
        onSearch: (_) {},
        onLook: (_) {},
        onSort: (_, _) {},
        onAdd: (_, _) async {},
        onTrash: (_) {},
        onEject: (_) {},
        onClose: () {},
        onBeginMove: () {},
      ),
    );
    await tester.pumpWidget(window(FolderLook.list));
    await expectScreen(tester, 'window_list', scheme);
    await tester.pumpWidget(window(FolderLook.tiles));
    await expectScreen(tester, 'window_tiles', scheme);
    // A window is not a phone at any size: it loses room, never its pointer.
    tester.view.physicalSize = const Size(820, 600);
    await tester.pumpWidget(window(FolderLook.list));
    await expectScreen(tester, 'window_medium', scheme);
    tester.view.physicalSize = const Size(480, 600);
    await tester.pumpWidget(window(FolderLook.list));
    await expectScreen(tester, 'window_small', scheme);
  });

  // In German, whose words run longest: a window's sidebar, columns and kinds.
  testScreens('in German', (tester, scheme) async {
    tester.view.physicalSize = const Size(1024, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.compact,
        locale: const Locale('de'),
        localizationsDelegates: const [FilesStrings.delegate],
        home: FilesWindowView(
          folder: trips(look: FolderLook.list),
          places: places,
          onOpen: (_) {},
          onGo: (_) {},
          onSearch: (_) {},
          onLook: (_) {},
          onSort: (_, _) {},
          onAdd: (_, _) async {},
          onTrash: (_) {},
          onEject: (_) {},
          onClose: () {},
          onBeginMove: () {},
        ),
      ),
    );
    await expectScreen(tester, 'german', scheme);
  });
}
