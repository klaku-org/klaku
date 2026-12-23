import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/data/repositories/keyboard_prefs.dart';
import 'package:klaku_keyboard/src/domain/field.dart';
import 'package:klaku_keyboard/src/ui/keyboard/keyboard_state.dart';
import 'package:klaku_keyboard/src/ui/keyboard/keyboard_view.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a sentence starts in a capital, and shift goes off after it', (tester) async {
    final f = Fixture();
    await f.pump(tester);
    expect(f.viewModel.shift, ShiftState.once);
    expect(find.text('Q'), findsOneWidget);
    await typeOut(tester, 'hi');
    expect(f.text, 'Hi');
    expect(find.text('q'), findsOneWidget);
  });

  testWidgets('shift pressed twice locks it; once more, off', (tester) async {
    final f = Fixture(field: const Field());
    await f.pump(tester);
    await press(tester, 'key.shift');
    await press(tester, 'key.shift');
    expect(f.viewModel.shift, ShiftState.locked);
    await typeOut(tester, 'ok');
    expect(f.text, 'OK');
    await press(tester, 'key.shift');
    await typeOut(tester, 'a');
    expect(f.text, 'OKa');
  });

  testWidgets('words are suggested as one is typed, and a suggestion chosen takes its place', (tester) async {
    final f = Fixture(field: const Field());
    await f.pump(tester);
    await tester.pump();
    await typeOut(tester, 'hel');
    expect(f.viewModel.suggestions, ['help', 'hello']);
    await tester.tap(find.text('hello'));
    await tester.pump();
    expect(f.text, 'hello ');
    // A stop after a word chosen takes the place of the space put after it.
    await press(tester, 'key..');
    expect(f.text, 'hello. ');
  });

  testWidgets('two spaces after a word end the sentence', (tester) async {
    final f = Fixture();
    await f.pump(tester);
    await withClock(Clock.fixed(DateTime(2026)), () async {
      await typeOut(tester, 'hi  ');
    });
    expect(f.text, 'Hi. ');
    expect(f.viewModel.shift, ShiftState.once);
  });

  testWidgets('backspace takes back what was typed; enter starts a line in prose', (tester) async {
    final f = Fixture(field: const Field(enter: Enter.newline));
    await f.pump(tester);
    await typeOut(tester, 'ab');
    await press(tester, 'key.backspace');
    await press(tester, 'key.enter');
    expect(f.text, 'a\n');
  });

  testWidgets('enter does what the field asks: a search', (tester) async {
    final f = Fixture(field: const Field(enter: Enter.search));
    await f.pump(tester);
    expect(find.byIcon(KIcons.search), findsOneWidget);
    await press(tester, 'key.enter');
    expect(f.input.actions, [Enter.search]);
    expect(f.text, isEmpty);
  });

  testWidgets('digits and symbols, and a space back to the letters', (tester) async {
    final f = Fixture(field: const Field());
    await f.pump(tester);
    await press(tester, 'key.symbols');
    await typeOut(tester, '42');
    await press(tester, 'key.more');
    await press(tester, 'key.π');
    await press(tester, 'key.space');
    expect(f.text, '42π ');
    expect(find.text('q'), findsOneWidget);
  });

  testWidgets('a number field opens on the digits, with nothing suggested', (tester) async {
    final f = Fixture(field: const Field(kind: FieldKind.number, suggests: false));
    await f.pump(tester);
    expect(find.text('1'), findsOneWidget);
    expect(f.viewModel.suggestions, isEmpty);
  });

  testWidgets('the space bar held asks for another keyboard; the platform is told the height', (tester) async {
    final f = Fixture();
    await f.pump(tester);
    expect(f.input.height, KeyboardView.heightOf(4));
    final finger = await tester.startGesture(tester.getCenter(find.text('space')));
    await tester.pump(KKeys.hold);
    await finger.up();
    expect(f.input.chosen, 1);
    expect(f.text, isEmpty);
    expect(f.input.taps, 0);
  });

  testWidgets('a cursor moved elsewhere is followed', (tester) async {
    final f = Fixture();
    await f.pump(tester);
    f.input.controller.value = const TextEditingValue(text: 'Ok. wor', selection: TextSelection.collapsed(offset: 7));
    await tester.pump();
    expect(f.viewModel.suggestions, ['world']);
    f.input.controller.selection = const TextSelection.collapsed(offset: 4);
    await tester.pump();
    expect(f.viewModel.shift, ShiftState.once);
  });

  group('a typo', () {
    testWidgets('is shown corrected as it is typed, and corrected as it is ended', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await typeOut(tester, 'teh');
      expect(f.viewModel.typed, 'teh');
      expect(f.viewModel.correction, 'the');
      expect(f.viewModel.suggestions.first, 'the');
      await typeOut(tester, ' wprld');
      await press(tester, 'key..');
      expect(f.text, 'the world.');
    });

    testWidgets('corrected, backspace puts it back as typed, and learns it', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await typeOut(tester, 'teh ');
      expect(f.text, 'the ');
      await press(tester, 'key.backspace');
      expect(f.text, 'teh ');
      expect(f.personal.words.learned, ['teh']);
      await typeOut(tester, 'teh ');
      expect(f.text, 'teh teh ');
    });

    testWidgets('kept as typed from the strip is not corrected', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await typeOut(tester, 'teh');
      await press(tester, 'suggestion.typed');
      expect(f.text, 'teh ');
    });

    testWidgets('is corrected before enter sends it', (tester) async {
      final f = Fixture(field: const Field(enter: Enter.send));
      await f.pump(tester);
      await typeOut(tester, 'teh');
      await press(tester, 'key.enter');
      expect(f.text, 'the');
      expect(f.input.actions, [Enter.send]);
    });

    testWidgets('is left alone with it turned off, in an address, or as a name', (tester) async {
      final off = Fixture(field: const Field());
      off.settings.set(KeyboardPrefs.autocorrect, false);
      await off.pump(tester);
      await typeOut(tester, 'teh ');
      expect(off.text, 'teh ');

      final address = Fixture(field: const Field(kind: FieldKind.url));
      await address.pump(tester);
      await typeOut(tester, 'teh ');
      expect(address.text, 'teh ');

      final name = Fixture(field: const Field());
      await name.pump(tester);
      await typeOut(tester, 'ok ');
      await press(tester, 'key.shift');
      await typeOut(tester, 'teh ');
      expect(name.text, 'ok Teh ');
    });
  });
}
