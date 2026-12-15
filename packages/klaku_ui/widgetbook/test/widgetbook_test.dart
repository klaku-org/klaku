import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_widgetbook/main.dart';

/// Every use case opens, under the default settings, without a fault.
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
    'files-and-places/ktrail/a-folder-in-folders',
    'files-and-places/ksidebar/places',
    'files-and-places/kfiletile/each-kind',
    'files-and-places/ktable/the-files-of-a-folder',
    'files-and-places/ktileboard/arranged-and-an-empty-cell-held',
    'files-and-places/together/choosing-and-dragging-and-a-sheet',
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
