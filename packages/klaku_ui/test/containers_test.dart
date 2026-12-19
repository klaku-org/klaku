import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('a toolbar is one Tab stop, the arrows moving along it', (tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(
      KApp(
        home: Column(
          children: [
            KToolbar(
              label: 'Text',
              tools: [
                KTool(icon: KIcons.bold, tooltip: 'Bold', onPressed: () => pressed.add('bold')),
                KTool(icon: KIcons.italic, tooltip: 'Italic', onPressed: () => pressed.add('italic')),
                KTool(icon: KIcons.strikethrough, tooltip: 'Strikethrough', onPressed: () => pressed.add('strike')),
              ],
            ),
            KButton(label: 'after', onPressed: () {}),
          ],
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(pressed, ['italic'], reason: 'the arrows move, and do not press');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(Focus.of(tester.element(find.text('after'))).hasFocus, isTrue, reason: 'one Tab leaves it');
  });

  testWidgets('a choice in a menu ticks the one chosen, and a screen reader hears it', (tester) async {
    await tester.pumpWidget(
      KApp(
        home: Column(
          children: [
            KMenuAnchor(
              items: [
                KMenuItem(label: 'Name', checked: true, onPressed: () {}),
                KMenuItem(label: 'Kind', checked: false, onPressed: () {}),
              ],
              builder: (context, menu, _) => KButton(label: 'open', onPressed: menu.open),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byIcon(KIcons.check), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Name')).dx,
      tester.getTopLeft(find.text('Kind')).dx,
      reason: 'the words line up, ticked or not',
    );
    expect(tester.getSemantics(find.text('Name')).flagsCollection.isChecked, ui.CheckedState.isTrue);
    expect(tester.getSemantics(find.text('Kind')).flagsCollection.isChecked, ui.CheckedState.isFalse);
  });

  testWidgets('a menu closes on a press outside it, as a popover does', (tester) async {
    await tester.pumpWidget(
      KApp(
        home: Column(
          children: [
            KMenuAnchor(
              items: [KMenuItem(label: 'one', onPressed: () {})],
              builder: (context, menu, _) => KButton(label: 'open', onPressed: menu.open),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(700, 500));
    await tester.pumpAndSettle();
    expect(find.text('one'), findsNothing);
  });

  testWidgets('an open menu holds the pointer: a press under it only closes it, and nothing scrolls', (tester) async {
    final menu = KMenuController();
    final pressed = <int>[];
    final scroll = ScrollController();
    // A context menu's anchor is the whole list, as in Files.
    await tester.pumpWidget(
      KApp(
        home: KMenuAnchor(
          controller: menu,
          items: [KMenuItem(label: 'one', onPressed: () {})],
          child: ListView(
            controller: scroll,
            children: [
              for (var i = 0; i < 40; i++)
                GestureDetector(
                  onTap: () => pressed.add(i),
                  child: SizedBox(height: 50, child: Text('row $i')),
                ),
            ],
          ),
        ),
      ),
    );
    Future<void> open() async {
      menu.openAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('one'), findsOneWidget);
    }

    await open();
    await tester.sendEventToBinding(const PointerScrollEvent(position: Offset(400, 400), scrollDelta: Offset(0, 200)));
    await tester.pumpAndSettle();
    expect(scroll.offset, 0, reason: 'the wheel does not scroll under it');
    expect(find.text('one'), findsOneWidget, reason: 'nor close it');

    await tester.drag(find.text('row 6'), const Offset(0, -200), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(scroll.offset, 0, reason: 'a drag only closes it');
    expect(find.text('one'), findsNothing);

    await open();
    await tester.tap(find.text('row 8'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('one'), findsNothing);
    expect(pressed, isEmpty, reason: 'a press only closes it');
    await tester.tap(find.text('row 8'));
    expect(pressed, [8], reason: 'closed, the list is pressed again');
  });

  group('a popover', () {
    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      KApp(
        home: Column(
          children: [
            KPopover(
              label: 'Rename',
              builder: (context, controller, _) => KButton(label: 'rename', onPressed: controller.open),
              content: (context) => const SizedBox(width: 200, child: KTextField(placeholder: 'Name')),
            ),
          ],
        ),
      ),
    );

    testWidgets('takes the focus as it opens, and Escape gives it back', (tester) async {
      await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(KTextField), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(KTextField), findsNothing);
      expect(Focus.of(tester.element(find.text('rename'))).hasFocus, isTrue);
    });

    testWidgets('closes on a press outside it', (tester) async {
      await pump(tester);
      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(700, 500));
      await tester.pumpAndSettle();
      expect(find.byType(KTextField), findsNothing);
    });
  });

  group('a split view', () {
    Future<double Function()> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var fraction = 0.3;
      await tester.pumpWidget(
        KApp(
          home: StatefulBuilder(
            builder: (context, setState) => KSplitView(
              fraction: fraction,
              onChanged: (f) => setState(() => fraction = f),
              semanticIdentifier: 'divider',
              start: const Text('list'),
              end: const Text('note'),
            ),
          ),
        ),
      );
      return () => fraction;
    }

    testWidgets('moves with the pointer, and keeps each pane its least', (tester) async {
      final fraction = await pump(tester);
      final handle = find.bySemanticsIdentifier('divider');
      await tester.drag(handle, const Offset(100, 0));
      await tester.pump();
      expect(fraction(), closeTo(0.4, 0.01));
      await tester.drag(handle, const Offset(-2000, 0));
      await tester.pump();
      expect(fraction() * (1000 - KSplitView.handleWidth), greaterThanOrEqualTo(160 - 1));
    });

    testWidgets('moves with the arrows, and Home and End', (tester) async {
      final fraction = await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(fraction(), greaterThan(0.3));
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect((1 - fraction()) * (1000 - KSplitView.handleWidth), closeTo(240, 0.5));
    });
  });

  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('containers, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(560, 320));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.compact,
          home: KSplitView(
            fraction: 0.4,
            onChanged: (_) {},
            minEnd: 160,
            start: Padding(
              padding: const EdgeInsets.all(KSpace.s16),
              child: KToolbar(
                label: 'Text',
                tools: [
                  KTool(icon: KIcons.bold, tooltip: 'Bold', selected: true, onPressed: () {}),
                  KTool(icon: KIcons.italic, tooltip: 'Italic', onPressed: () {}),
                ],
              ),
            ),
            end: Padding(
              padding: const EdgeInsets.all(KSpace.s16),
              child: Align(
                alignment: Alignment.topLeft,
                child: KPopover(
                  label: 'Rename',
                  builder: (context, c, _) => KButton(label: 'rename', onPressed: c.open),
                  content: (context) => const SizedBox(width: 200, child: KTextField(placeholder: 'Name')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('rename'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/containers_$name.png'));
    });
  }
}
