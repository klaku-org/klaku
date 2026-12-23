import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_widgetbook/main.dart';

/// Every use case opens with the default settings without errors.
void main() {
  const paths = [
    'foundations/grid/every-state',
    'foundations/colour/every-state',
    'foundations/type/every-state',
    'foundations/icons/every-state',
    'components/buttons/every-state',
    'components/toggles/every-state',
    'components/fields/every-state',
    'components/inputs/every-state',
    'components/lists/every-state',
    'components/tiles/every-state',
    'components/pivots/every-state',
    'components/menus/every-state',
    'components/dialogs/every-state',
    'components/feedback/every-state',
    'components/containers/every-state',
    'components/kemojipicker/every-emoji-and-a-field-to-open-them',
    'components/kqrcode/an-invitation',
    'components/ktoday/now',
    'components/kwallpaper/a-picture-behind-pages',
    'files-and-places/ktrail/a-folder-in-folders',
    'files-and-places/ktrail/ending-in-the-place-itself',
    'files-and-places/ksidebar/places',
    'files-and-places/ksidebar/a-window-with-one-line-of-chrome',
    'files-and-places/appscreen/by-input-and-width',
    'files-and-places/kfiletile/each-kind',
    'files-and-places/ktable/the-files-of-a-folder',
    'files-and-places/ktileboard/arranged-and-an-empty-cell-held',
    'files-and-places/together/choosing-and-dragging-and-a-sheet',
    'apps/calculator/calculatorview/as-it-opens',
    'apps/calculator/calculatorview/a-sum-being-written',
    'apps/calculator/calculatorview/sums-done-on-the-tape',
    'apps/calculator/calculatorview/a-sum-with-no-answer',
    'apps/connect/devicesview/paired-devices-and-one-pinged',
    'apps/connect/devicesview/no-devices-yet',
    'apps/connect/devicesview/not-running',
    'apps/connect/deviceview/online-and-pinged',
    'apps/connect/deviceview/pinging',
    'apps/connect/deviceview/offline',
    'apps/connect/pairview/an-invitation-to-show',
    'apps/connect/pairview/a-pairing-that-failed',
    'apps/connect/scanview/the-camera',
    'apps/connect/scanview/a-camera-that-cannot-be-used',
    'apps/desktop/desktopview/windows-open-and-one-in-use',
    'apps/desktop/desktopview/a-window-filling-the-desk',
    'apps/desktop/desktopview/a-window-put-away',
    'apps/desktop/desktopview/nothing-open',
    'apps/files/folderview/a-folder-on-the-desktop',
    'apps/files/folderview/three-folders-deep',
    'apps/files/folderview/things-chosen',
    'apps/files/folderview/nothing-in-it',
    'apps/files/folderview/a-search-that-finds-none',
    'apps/files/folderview/being-read',
    'apps/files/homeview/the-desktop-lived-with',
    'apps/files/homeview/over-a-picture',
    'apps/files/homeview/a-new-desktop',
    'apps/files/homeview/nothing-on-it',
    'apps/files/homeview/every-app',
    'apps/files/homeview/an-app-searched-for',
    'apps/files/addhereview/what-can-be-added',
    'apps/files/homesettingsview/transparency-on',
    'apps/files/homesettingsview/transparency-off',
    'apps/files/storageaccessview/asking-leave',
    'apps/files/fileswindowview/the-desktop-folder',
    'apps/files/fileswindowview/a-folder-on-the-desktop',
    'apps/files/fileswindowview/nothing-in-it',
    'apps/files/fileswindowview/its-sidebar-shut',
    'apps/keyboard/keyboardview/each-page',
    'apps/keyboard/keyboardview/words-suggested',
    'apps/keyboard/keyboardview/asked-whether-to-forget-a-word',
    'apps/keyboard/keyboardview/emoji',
    'apps/keyboard/setupview/each-step',
  ];

  for (final path in paths) {
    testWidgets(path, (tester) async {
      await tester.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(KlakuWidgetbook(initialRoute: '/?path=$path'));
      // A fixed time: what runs forever, as unknown progress does, never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Welcome to Widgetbook'), findsNothing, reason: 'the path names a use case');
    });
  }
}
