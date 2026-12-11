import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_agent/testing.dart';
import 'package:klaku_keyboard/src/domain/emoji.dart';
import 'package:klaku_keyboard/src/ui/keyboard/emoji_picker.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

void main() {
  group('the list', () {
    final groups = parseEmoji(File('assets/emoji/emoji.txt').readAsStringSync());

    test("Unicode's groups, in its order, but its parts of emoji", () {
      expect(groups.map((g) => g.name), [
        'Smileys & Emotion', 'People & Body', 'Animals & Nature', 'Food & Drink', 'Travel & Places', 'Activities', 'Objects', 'Symbols', 'Flags',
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

  group('the picker', () {
    Future<Fixture> open(WidgetTester tester) async {
      final f = Fixture();
      await f.pump(tester);
      await press(tester, 'key.emoji');
      await tester.pumpAndSettle();
      return f;
    }

    testWidgets('an emoji pressed is typed, and kept first among the recent', (tester) async {
      final f = await open(tester);
      await tester.tap(find.text('😀'));
      await tester.pump();
      expect(f.text, '😀');
      expect(find.text('recent'), findsOneWidget);
      // Backspace takes the whole emoji.
      await press(tester, 'key.backspace');
      expect(f.text, isEmpty);
    });

    testWidgets("a hand held offers its tones; the one chosen is typed, and shown from then on", (tester) async {
      final f = await open(tester);
      await tester.tap(find.bySemanticsLabel('people & body'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('👋'));
      await tester.pump();
      await expectAgentReady(tester);
      await tester.tap(find.text('👋🏽'));
      await tester.pump();
      expect(f.text, '👋🏽');
      expect(find.text('👋'), findsNothing);
      expect(find.text('👋🏽'), findsNWidgets(2), reason: 'among the recent, and in its place');
    });

    testWidgets('a group pressed scrolls to it, and is shown as the one scrolled to', (tester) async {
      await open(tester);
      expect(find.text('🍎'), findsNothing);
      await tester.tap(find.bySemanticsLabel('food & drink'));
      await tester.pumpAndSettle();
      expect(find.text('🍎'), findsOneWidget);
      final food = tester.widget<KSurface>(find.ancestor(of: find.byIcon(KIcons.apple), matching: find.byType(KSurface)));
      expect(food.selected, isTrue);
    });

    testWidgets('the first emoji typed adds the recent ones, and the group shown stays the one marked', (tester) async {
      await open(tester);
      await tester.tap(find.bySemanticsLabel('people & body'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('👋'));
      await tester.pumpAndSettle();
      KSurface groupOf(IconData icon) => tester.widget<KSurface>(find.ancestor(of: find.byIcon(icon), matching: find.byType(KSurface)));
      expect(groupOf(KIcons.hand).selected, isTrue);
      expect(groupOf(KIcons.smile).selected, isFalse);
      // And the hands are still in view, though the recent ones came above.
      expect(find.text('🤚'), findsOneWidget);
      expect(find.text('🩶'), findsNothing, reason: 'the end of the smileys, scrolled past');
    });

    testWidgets('the keyboard is as tall on the emoji as on the letters; abc goes back', (tester) async {
      await open(tester);
      final tall = tester.getSize(find.byType(EmojiPicker)).height;
      expect(tall, greaterThan(EmojiPicker.barHeight + 3 * EmojiPicker.cell));
      await expectAgentReady(tester);
      await press(tester, 'key.letters');
      expect(find.text('Q'), findsOneWidget);
    });
  });
}
