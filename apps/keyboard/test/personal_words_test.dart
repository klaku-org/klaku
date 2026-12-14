import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/domain/field.dart';
import 'package:klaku_keyboard/src/domain/personal_words.dart';
import 'package:klaku_keyboard/src/domain/words.dart';
import 'package:klaku_keyboard/src/ui/setup/setup_page.dart';
import 'package:klaku_keyboard/src/ui/setup/setup_view_model.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'agent_test.dart' show FakeSetup;
import 'support.dart';

void main() {
  group('the words', () {
    test('a word typed to its end twice is learned', () {
      var words = const PersonalWords().typed('Klaku');
      expect(words.knows('klaku'), isFalse);
      words = words.typed('Klaku');
      expect(words.knows('klaku'), isTrue);
      expect(words.learned, ['Klaku']);
    });

    test('a capital that only starts a sentence does not change its spelling', () {
      final words = const PersonalWords().typed('ngl').typed('Ngl', atStart: true);
      expect(words.learned, ['ngl']);
    });

    test('added by hand, at once; forgotten, gone', () {
      final words = const PersonalWords().add('Atlanta');
      expect(words.knows('atlanta'), isTrue);
      expect(words.forget('ATLANTA').learned, isEmpty);
    });

    test('kept as JSON, and a broken file is none', () {
      final words = const PersonalWords().add('Klaku').typed('yeet');
      final read = PersonalWords.fromJson(words.toJson());
      expect(read.learned, ['Klaku']);
      expect(read.typed('yeet').knows('yeet'), isTrue);
      expect(PersonalWords.fromJson('nonsense').learned, isEmpty);
    });

    test('a word to learn is letters, two or more', () {
      expect(isLearnable("y'all"), isTrue);
      expect(isLearnable('x'), isFalse);
      expect(isLearnable('h4x'), isFalse);
      expect(isLearnable('-ish'), isFalse);
    });

    test('suggested as the list\'s words are, a name in its capital', () {
      final words = Words({'kettle': 90});
      expect(words.suggest('k', own: {'Klaku': 140}), ['Klaku', 'kettle']);
      expect(words.suggest('klaku', own: {'Klaku': 140}).first, 'Klaku');
      expect(words.suggest('Klaky', own: {'Klaku': 140}), ['Klaku']);
    });

    test('one\'s own come before the list\'s, but for the word typed itself', () {
      final words = Words({'to': 215, 'go': 200, 'so': 210, 'zone': 150, 'he': 220});
      expect(words.suggest('zo', own: {'zorb': 140}).first, 'zorb');
      expect(words.suggest('zorv', own: {'zorb': 140}).first, 'zorb');
      expect(words.suggest('he', own: {'hello-kitty': 140}), ['he', 'hello-kitty']);
    });
  });

  group('the keyboard', () {
    testWidgets('learns a word typed twice, keeps it, and suggests it', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await typeOut(tester, 'klaku klaku ');
      await typeOut(tester, 'kla');
      expect(f.viewModel.suggestions, ['klaku']);
      await f.personal.saved;
      expect((await f.wordsFile.read()).knows('klaku'), isTrue);
    });

    testWidgets('a hyphenated word is learned whole, and suggested whole', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await typeOut(tester, 'e-bike e-bike ');
      expect(f.personal.words.learned, ['e-bike']);
      await typeOut(tester, 'e-b');
      expect(f.viewModel.suggestions, ['e-bike']);
      await tester.tap(find.text('e-bike'));
      await tester.pump();
      expect(f.text, 'e-bike e-bike e-bike ');
    });

    testWidgets('learns nothing in the list, in a password, or a field that asks for no suggestions', (tester) async {
      final f = Fixture(field: const Field(kind: FieldKind.password, suggests: false));
      await f.pump(tester);
      await typeOut(tester, 'hunter hunter ');
      expect(f.personal.words.learned, isEmpty);

      final g = Fixture(field: const Field());
      await g.pump(tester);
      await typeOut(tester, 'hello hello ');
      expect(g.personal.words.learned, isEmpty);
    });

    testWidgets('a word of one\'s own held in the suggestions is asked about, and forgotten', (tester) async {
      final f = Fixture(field: const Field());
      f.personal.add('klaku');
      await f.pump(tester);
      await typeOut(tester, 'kl');
      await tester.longPress(find.text('klaku'));
      await tester.pump();
      expect(find.text('Forget “klaku”?'), findsOneWidget);
      await tester.tap(find.text('forget'));
      await tester.pump();
      expect(f.personal.words.learned, isEmpty);
      expect(f.viewModel.suggestions, isEmpty);
    });

    testWidgets('a field focused reads the words again, as the app may have changed them', (tester) async {
      final f = Fixture(field: const Field());
      await f.pump(tester);
      await f.wordsFile.write(const PersonalWords().add('Atlanta'));
      f.input.start();
      await tester.pump();
      await typeOut(tester, 'atl');
      expect(f.viewModel.suggestions, ['Atlanta']);
    });
  });

  testWidgets('the app lists the words, adds one, and deletes one', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = Fixture().personal..add('Klaku');
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: SetupPage(viewModel: SetupViewModel(FakeSetup(SetupStep.chosen), store))));
    await tester.pumpAndSettle();
    expect(find.text('Klaku'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'Atlanta');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(store.words.learned, ['Atlanta', 'Klaku']);
    await tester.tap(find.bySemanticsLabel('Delete Klaku'));
    await tester.pump();
    expect(store.words.learned, ['Atlanta']);
  });
}
