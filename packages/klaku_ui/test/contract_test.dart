import 'dart:io';
import 'dart:ui' show SemanticsAction;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// The contract every interactive component keeps: it can be given an
/// identifier, and that identifier is on the semantics node agents and screen
/// readers act on.
void main() {
  // Each interactive component, named `it`, with something to do.
  final components = <String, Widget>{
    'KButton': KButton(label: 'go', semanticIdentifier: 'it', onPressed: () {}),
    'KIconButton': KIconButton(icon: KIcons.plus, tooltip: 'Add', semanticIdentifier: 'it', onPressed: () {}),
    'KCaptionButton': KCaptionButton(caption: KCaption.close, semanticIdentifier: 'it', onPressed: () {}),
    'KCommandButton': KCommandButton(icon: KIcons.plus, label: 'new', semanticIdentifier: 'it', onPressed: () {}),
    'KCheckbox': KCheckbox(value: false, label: 'On', semanticIdentifier: 'it', onChanged: (_) {}),
    'KSwitch': KSwitch(value: false, semanticLabel: 'On', semanticIdentifier: 'it', onChanged: (_) {}),
    'KSegmented': KSegmented<int>(
      segments: const [
        KSegment(value: 1, label: 'one', semanticIdentifier: 'it'),
        KSegment(value: 2, label: 'two'),
      ],
      selected: 2,
      onChanged: (_) {},
    ),
    'KSwatchPicker': KSwatchPicker<KSwatchName>(
      values: KSwatchName.values,
      selected: KSwatchName.sky,
      onSelected: (_) {},
      colorOf: (v) => KSwatches.light[v].paper,
      labelOf: (v) => v.name,
      identifierOf: (v) => v == KSwatchName.butter ? 'it' : 'swatch.${v.name}',
    ),
    'KListRow': KListRow(title: const Text('Groceries'), semanticIdentifier: 'it', onPressed: () {}),
    'KTile': KTile(label: 'Phone', semanticIdentifier: 'it', onPressed: () {}, child: const SizedBox()),
    'KAppTile': KAppTile(label: 'Phone', swatch: KSwatchName.sky, semanticIdentifier: 'it', onPressed: () {}),
    'KMenuItem': KMenuItem(label: 'Settings…', semanticIdentifier: 'it', onPressed: () {}),
    'KTextField': const KTextField(placeholder: 'Search', semanticIdentifier: 'it'),
    'KRadioGroup': KRadioGroup<int>(
      choices: const [
        KRadio(value: 1, label: 'one', semanticIdentifier: 'it'),
        KRadio(value: 2, label: 'two'),
      ],
      selected: 1,
      onChanged: (_) {},
    ),
    'KSlider': KSlider(label: 'Size', value: 0.5, semanticIdentifier: 'it', onChanged: (_) {}),
    'KSelect': KSelect<int>(
      label: 'Size',
      values: const [1, 2],
      selected: 1,
      labelOf: (v) => '$v',
      semanticIdentifier: 'it',
      onChanged: (_) {},
    ),
    'KSearchField': const KSearchField(semanticIdentifier: 'it'),
    'KLink': KLink('klaku.org', semanticIdentifier: 'it', onPressed: () {}),
    'KCrumb': KPageTitle(
      title: 'Lisbon',
      trail: [KCrumb(label: 'Trips', semanticIdentifier: 'it', onPressed: () {})],
    ),
    'KCrumb menu': KPageTitle(
      title: 'Lisbon',
      trail: [KCrumb(label: 'Trips', semanticIdentifier: 'trips', items: const [], onPressed: () {})],
    ),
    'KSidebarItem': KSidebar(
      label: 'Places',
      sections: [
        KSidebarSection(
          items: [KSidebarItem(label: 'Desktop', icon: KIcons.layoutGrid, semanticIdentifier: 'it', onPressed: () {})],
        ),
      ],
    ),
    'KFileTile': SizedBox(
      width: 120,
      height: 120,
      child: KFileTile.folder(name: 'Trips', semanticIdentifier: 'it', onPressed: () {}),
    ),
    'KTable': SizedBox(
      width: 400,
      height: 120,
      child: KTable<String>(
        columns: [KColumn(label: 'Name', cell: (_, r) => Text(r))],
        rows: const ['Taxes.ods'],
        identifierOf: (_) => 'it',
        onPressed: (_) {},
      ),
    ),
    'KSelectionBar': KSelectionBar(
      selection: KSelection<String>()..start('a'),
      semanticIdentifier: 'it',
      actions: const [],
    ),
  };

  for (final MapEntry(key: name, value: component) in components.entries) {
    testWidgets('$name is named on the node that is acted on', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        KApp(
          home: Center(
            child: SizedBox(width: 400, height: 200, child: Center(child: component)),
          ),
        ),
      );
      final node = tester.getSemantics(find.bySemanticsIdentifier(name == 'KCrumb menu' ? 'trips.menu' : 'it'));
      final data = node.getSemanticsData();
      final acts = [
        SemanticsAction.tap,
        SemanticsAction.focus,
        SemanticsAction.increase,
        SemanticsAction.longPress,
      ].any(data.hasAction);
      expect(acts, isTrue, reason: '$name: #it is on a node with nothing to do');
      semantics.dispose();
    });
  }

  test('every component that is pressed or changed takes a semanticIdentifier', () {
    final missing = <String>[];
    for (final file in Directory(
      'lib/src/components',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      for (final match in RegExp(r'^class (K\w+)[^{]*\{(.*?)^\}', multiLine: true, dotAll: true).allMatches(source)) {
        final (name, body) = (match[1]!, match[2]!);
        final acts = RegExp(
          r'final (VoidCallback|KPressCallback|ValueChanged<[^>]+>)\?? (onPressed|onChanged|onSelected);',
        ).hasMatch(body);
        final named = body.contains('semanticIdentifier') || body.contains('identifierOf');
        if (acts && !named) missing.add('$name (${file.path})');
      }
    }
    expect(missing, isEmpty, reason: 'An agent names a control by its semanticIdentifier');
  });

  group('a choice is one Tab stop, the arrows choosing', () {
    testWidgets('segments', (tester) async {
      var selected = 2;
      await tester.pumpWidget(
        KApp(
          home: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                KSegmented<int>(
                  segments: const [
                    KSegment(value: 1, label: 'one'),
                    KSegment(value: 2, label: 'two'),
                    KSegment(value: 3, label: 'three'),
                  ],
                  selected: selected,
                  onChanged: (v) => setState(() => selected = v),
                ),
                KButton(label: 'after', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(Focus.of(tester.element(find.text('two'))).hasFocus, isTrue, reason: 'Tab lands on the chosen one');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(selected, 3);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(selected, 1, reason: 'the arrows wrap');
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(selected, 3);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(Focus.of(tester.element(find.text('after'))).hasFocus, isTrue, reason: 'one Tab leaves the group');
    });

    testWidgets('right to left, the arrows are mirrored', (tester) async {
      var selected = 1;
      await tester.pumpWidget(
        KApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) => KSegmented<int>(
                segments: const [
                  KSegment(value: 1, label: 'one'),
                  KSegment(value: 2, label: 'two'),
                ],
                selected: selected,
                onChanged: (v) => setState(() => selected = v),
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(selected, 2);
    });
  });

  testWidgets('a pressable that takes no focus leaves it in the field typed in', (tester) async {
    final field = FocusNode();
    addTearDown(field.dispose);
    var pressed = 0;
    await tester.pumpWidget(
      KApp(
        home: Column(
          children: [
            KTextField(focusNode: field, placeholder: 'Type'),
            KButton(label: 'hello', takesFocus: false, onPressed: () => pressed++),
          ],
        ),
      ),
    );
    field.requestFocus();
    await tester.pump();
    await tester.tap(find.text('hello'));
    await tester.pump();
    expect(pressed, 1);
    expect(field.hasFocus, isTrue);
  });
}
