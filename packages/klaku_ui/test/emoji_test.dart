import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  group('the list', () {
    final groups = KEmojiGroup.parse(File('assets/emoji/emoji.txt').readAsStringSync());

    test("Unicode's groups, in its order, but its parts of emoji", () {
      expect(groups.map((g) => g.name), [
        'Smileys & Emotion',
        'People & Body',
        'Animals & Nature',
        'Food & Drink',
        'Travel & Places',
        'Activities',
        'Objects',
        'Symbols',
        'Flags',
      ]);
      expect(groups.first.emoji.first.text, '😀');
      expect(groups.expand((g) => g.emoji).length, greaterThan(1800));
    });

    test('a hand comes in five skin tones, named for them', () {
      final wave = groups[1].emoji.firstWhere((e) => e.name == 'waving hand');
      expect(wave.tones.map((t) => t.text), ['👋🏻', '👋🏼', '👋🏽', '👋🏾', '👋🏿']);
      expect(wave.tones.first.name, 'waving hand, light skin tone');
    });

    test('a keycap is an emoji, not a group', () {
      expect(groups[7].emoji.map((e) => e.text), contains('#️⃣'));
    });

    test('only what a system can draw: Android 10 has emoji up to 12', () {
      final android10 = [for (final g in groups) g.upTo(12)];
      final all = android10.expand((g) => g.emoji);
      expect(all.any((e) => e.name == 'melting face'), isFalse);
      expect(all.any((e) => e.name == 'grinning face'), isTrue);
      // A kiss came in 2.0, its tones in 13.1: it is offered without them.
      expect(all.firstWhere((e) => e.name == 'kiss: woman, man').tones, isEmpty);
    });
  });

  test('what is chosen is kept first, once, and a tone chosen is how it shows', () {
    final memory = KEmojiMemory(count: 2);
    const wave = KEmoji('👋', 'waving hand', tones: [KEmoji('👋🏽', 'waving hand, medium skin tone')]);
    memory.chose(const KEmoji('😀', 'grinning face'));
    memory.chose(wave.tones.single, of: wave);
    memory.chose(const KEmoji('😀', 'grinning face'));
    expect(memory.recent.map((e) => e.text), ['😀', '👋🏽']);
    expect(memory.shown(wave).text, '👋🏽');
    memory.dispose();
  });

  group('a field', () {
    Future<TextEditingController> pumpField(
      WidgetTester tester, {
      bool readOnly = false,
      bool obscure = false,
      ValueChanged<String>? onChanged,
    }) async {
      // Read from the assets for real, once, outside the test's clock.
      await tester.runAsync(KEmoji.drawable);
      final controller = TextEditingController(text: 'hi ');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        KApp(
          density: KDensity.compact,
          home: Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: 240,
                child: KTextField(
                  controller: controller,
                  readOnly: readOnly,
                  obscureText: obscure,
                  onChanged: onChanged,
                  autofocus: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testWidgets('opens the emoji on Ctrl+., under the caret, and types the one pressed there', (tester) async {
      final changes = <String>[];
      final controller = await pumpField(tester, onChanged: changes.add);
      expect(find.byType(KEmojiPicker), findsNothing);
      await ctrl(tester, LogicalKeyboardKey.period);
      expect(find.byType(KEmojiPicker), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(KEmojiPicker)).dy,
        greaterThan(tester.getBottomLeft(find.byType(EditableText)).dy),
        reason: 'under the line typed on',
      );

      await tester.tap(find.text('😀'));
      await tester.pumpAndSettle();
      expect(controller.text, 'hi 😀');
      expect(
        controller.selection,
        const TextSelection.collapsed(offset: 'hi 😀'.length),
        reason: 'the caret after it, to go on typing',
      );
      expect(changes, ['hi 😀']);
      expect(find.byType(KEmojiPicker), findsNothing, reason: 'put away once one is chosen');
      expect(
        FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<KTextField>(),
        isNotNull,
        reason: 'the field keeps the focus',
      );
      expect(KEmojiMemory.instance.recent.first.text, '😀');
    });

    testWidgets('Ctrl+; opens them too, and Escape puts them away untouched', (tester) async {
      final controller = await pumpField(tester);
      await ctrl(tester, LogicalKeyboardKey.semicolon);
      expect(find.byType(KEmojiPicker), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(KEmojiPicker), findsNothing);
      expect(controller.text, 'hi ');
    });

    testWidgets('a field that cannot be typed in, or hides what is typed, offers none', (tester) async {
      await pumpField(tester, readOnly: true);
      await ctrl(tester, LogicalKeyboardKey.period);
      expect(find.byType(KEmojiPicker), findsNothing);
      await pumpField(tester, obscure: true);
      await ctrl(tester, LogicalKeyboardKey.period);
      expect(find.byType(KEmojiPicker), findsNothing);
    });
  });
}
