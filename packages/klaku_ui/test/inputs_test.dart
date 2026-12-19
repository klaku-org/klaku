import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  testWidgets('a radio group: Tab to the chosen one, the arrows choose, heard as a group', (tester) async {
    final semantics = tester.ensureSemantics();
    var size = 'medium';
    await tester.pumpWidget(
      KApp(
        home: StatefulBuilder(
          builder: (context, setState) => KRadioGroup<String>(
            choices: const [
              KRadio(value: 'small', label: 'Small'),
              KRadio(value: 'medium', label: 'Medium'),
              KRadio(value: 'large', label: 'Large'),
            ],
            selected: size,
            onChanged: (v) => setState(() => size = v),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(size, 'large');
    expect(
      tester.getSemantics(find.text('Large')),
      isSemantics(
        label: 'Large',
        isChecked: true,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        isFocused: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(find.text('Small'));
    await tester.pump();
    expect(size, 'small');
    semantics.dispose();
  });

  group('a slider', () {
    Future<double Function()> pump(WidgetTester tester, {TextDirection direction = TextDirection.ltr}) async {
      var value = 0.5;
      await tester.pumpWidget(
        KApp(
          home: Directionality(
            textDirection: direction,
            child: Center(
              child: SizedBox(
                width: 200,
                child: StatefulBuilder(
                  builder: (context, setState) =>
                      KSlider(label: 'Text size', value: value, step: 0.1, onChanged: (v) => setState(() => value = v)),
                ),
              ),
            ),
          ),
        ),
      );
      return () => value;
    }

    testWidgets('is moved by the keys', (tester) async {
      final value = await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(value(), closeTo(0.6, 1e-9));
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(value(), 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      expect(value(), closeTo(0.1, 1e-9));
    });

    testWidgets('right to left, the arrows run the other way', (tester) async {
      final value = await pump(tester, direction: TextDirection.rtl);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(value(), closeTo(0.4, 1e-9));
    });

    testWidgets('is moved by a finger along it', (tester) async {
      final value = await pump(tester);
      final box = tester.getRect(find.byType(KSlider));
      await tester.tapAt(Offset(box.right - 2, box.center.dy));
      await tester.pump();
      expect(value(), 1);
      await tester.drag(find.byType(KSlider), const Offset(-1000, 0));
      await tester.pump();
      expect(value(), 0);
    });

    testWidgets('is heard, and moved a step at a time, by a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      final value = await pump(tester);
      final node = tester.getSemantics(find.byType(KSlider));
      expect(node.label, 'Text size');
      expect(node.value, '0.50');
      tester.semantics.increase(find.semantics.byLabel('Text size'));
      await tester.pump();
      expect(value(), closeTo(0.6, 1e-9));
      semantics.dispose();
    });
  });

  testWidgets('a select shows its value, and its menu chooses another', (tester) async {
    var colour = 'yellow';
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) => KSelect<String>(
              label: 'Colour of new notes',
              values: const ['yellow', 'green', 'blue'],
              selected: colour,
              labelOf: (v) => v,
              onChanged: (v) => setState(() => colour = v),
            ),
          ),
        ),
      ),
    );
    expect(find.text('yellow'), findsOneWidget);
    await tester.tap(find.text('yellow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('blue'));
    await tester.pumpAndSettle();
    expect(colour, 'blue');
    expect(find.text('green'), findsNothing, reason: 'the menu closed');
  });

  testWidgets('a field is a well with no edge, ringed once typed in, and edged at high contrast', (tester) async {
    Future<BoxDecoration> box({KContrast contrast = KContrast.normal, String? error}) async {
      await tester.pumpWidget(
        KApp(
          contrast: contrast,
          home: Center(
            child: SizedBox(
              width: 200,
              child: KTextField(placeholder: 'Name', errorText: error),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
              .widget<AnimatedContainer>(
                find.descendant(of: find.byType(KTextField), matching: find.byType(AnimatedContainer)),
              )
              .decoration!
          as BoxDecoration;
    }

    Color edgeOf(BoxDecoration d) => (d.border! as Border).top.color;
    final rest = await box();
    expect(edgeOf(rest).a, 0, reason: 'the fill says where to type');
    expect(rest.boxShadow, isEmpty);
    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    final focused =
        tester
                .widget<AnimatedContainer>(
                  find.descendant(of: find.byType(KTextField), matching: find.byType(AnimatedContainer)),
                )
                .decoration!
            as BoxDecoration;
    expect(edgeOf(focused).a, 1, reason: 'ringed while typed in');
    expect(focused.boxShadow, isNotEmpty);
    expect(edgeOf(await box(error: 'Wrong')).a, 1, reason: 'edged in danger when wrong');
    expect(edgeOf(await box(contrast: KContrast.high)).a, 1, reason: 'at high contrast an edge says where it is');
  });

  testWidgets('a search field clears by its button, or by Escape', (tester) async {
    final typed = <String>[];
    await tester.pumpWidget(
      KApp(
        home: Center(
          child: SizedBox(width: 300, child: KSearchField(onChanged: typed.add)),
        ),
      ),
    );
    expect(find.byTooltip('Clear'), findsNothing, reason: 'nothing to clear');
    await tester.enterText(find.byType(EditableText), 'milk');
    await tester.pump();
    await tester.tap(find.byTooltip('Clear'));
    await tester.pump();
    expect(find.text('milk'), findsNothing);
    expect(typed.last, '');

    await tester.enterText(find.byType(EditableText), 'bread');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.text('bread'), findsNothing);
  });

  testWidgets('a link is heard as one', (tester) async {
    final semantics = tester.ensureSemantics();
    var went = 0;
    await tester.pumpWidget(
      KApp(
        home: Center(child: KLink('klaku.org', onPressed: () => went++)),
      ),
    );
    expect(
      tester.getSemantics(find.text('klaku.org')),
      isSemantics(
        label: 'klaku.org',
        isLink: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    await tester.tap(find.text('klaku.org'));
    expect(went, 1);
    semantics.dispose();
  });

  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('inputs, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          home: Padding(
            padding: const EdgeInsets.all(KSpace.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KRadioGroup<int>(
                  choices: const [
                    KRadio(value: 1, label: 'Follow the system'),
                    KRadio(value: 2, label: 'Light'),
                    KRadio(value: 3, label: 'Dark'),
                  ],
                  selected: 1,
                  onChanged: (_) {},
                ),
                const SizedBox(height: KSpace.s16),
                KSlider(label: 'Text size', value: 0.3, onChanged: (_) {}),
                KSlider(label: 'Disabled', value: 0.7, onChanged: null),
                const SizedBox(height: KSpace.s16),
                Row(
                  children: [
                    KSelect<String>(
                      label: 'Colour',
                      values: const ['butter', 'sage'],
                      selected: 'butter',
                      labelOf: (v) => v,
                      onChanged: (_) {},
                    ),
                    const SizedBox(width: KSpace.s16),
                    KLink('klaku.org', onPressed: () {}),
                  ],
                ),
                const SizedBox(height: KSpace.s16),
                SizedBox(
                  width: 300,
                  child: KSearchField(controller: TextEditingController(text: 'groceries')),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/inputs_$name.png'));
    });
  }
}
