import 'dart:ui' show CheckedState;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  group('a table while choosing', () {
    Widget table(
      Set<String> ticked, {
      ValueChanged<bool>? onCheckAll,
      List<String> rows = const ['a', 'b', 'c'],
      bool loading = false,
    }) => KApp(
      density: KDensity.compact,
      home: SizedBox(
        width: 500,
        height: 300,
        child: KTable<String>(
          columns: [KColumn(label: 'Name', cell: (_, r) => Text(r))],
          rows: rows,
          checkedOf: (r) => ticked.contains(r),
          onCheckAll: onCheckAll,
          loading: loading,
          empty: const KEmpty(title: 'nothing here'),
        ),
      ),
    );

    testWidgets('its header box ticks all, a dash when some are, and none when all are', (tester) async {
      final semantics = tester.ensureSemantics();
      final asked = <bool>[];
      await tester.pumpWidget(table({'a'}, onCheckAll: asked.add));
      final all = find.bySemanticsLabel('Select all');
      expect(tester.getSemantics(all).getSemanticsData().flagsCollection.isChecked, isNot(CheckedState.isTrue));
      await tester.tap(all);
      expect(asked, [true], reason: 'some ticked, it ticks them all, as DataTable does');
      await tester.pumpWidget(table({'a', 'b', 'c'}, onCheckAll: asked.add));
      await tester.tap(all);
      expect(asked, [true, false]);
      semantics.dispose();
    });

    testWidgets('with no rows it says so, and loading it shows dots instead', (tester) async {
      await tester.pumpWidget(table({}, rows: const []));
      expect(find.text('nothing here'), findsOneWidget);
      await tester.pumpWidget(table({}, rows: const [], loading: true));
      expect(find.text('nothing here'), findsNothing);
      expect(find.byType(KProgress), findsOneWidget);
    });
  });

  group('a selection bar', () {
    Future<KSelection<String>> pump(WidgetTester tester) async {
      final selection = KSelection<String>();
      await tester.pumpWidget(
        KApp(
          density: KDensity.compact,
          home: Column(
            children: [
              KButton(label: 'elsewhere', onPressed: () {}),
              const Spacer(),
              KSelectionBar(
                selection: selection,
                actions: [KCommandButton(icon: KIcons.trash2, label: 'delete', onPressed: () {})],
              ),
            ],
          ),
        ),
      );
      return selection;
    }

    testWidgets('F6 moves the keyboard into it, and back', (tester) async {
      final selection = await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final elsewhere = Focus.of(tester.element(find.text('elsewhere')));
      expect(elsewhere.hasFocus, isTrue);
      selection.start('a');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      expect(elsewhere.hasFocus, isFalse);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'KSelectionBar');
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      expect(elsewhere.hasFocus, isTrue);
    });

    testWidgets('it is heard going', (tester) async {
      final selection = await pump(tester);
      selection.start('a');
      await tester.pump();
      tester.takeAnnouncements();
      selection.clear();
      await tester.pump();
      expect(tester.takeAnnouncements().map((a) => a.message), ['Selection cleared']);
    });
  });

  test('Shift chooses from the last ticked to the one pressed', () {
    final selection = KSelection<String>()..toggle('b');
    selection.extendTo('d', ['a', 'b', 'c', 'd', 'e']);
    expect(selection.chosen, {'b', 'c', 'd'});
    selection.extendTo('a', ['a', 'b', 'c', 'd', 'e']);
    expect(selection.chosen, {'a', 'b', 'c', 'd'});
    selection.clear();
    selection.extendTo('c', ['a', 'b', 'c']);
    expect(selection.chosen, {'c'});
  });
}
