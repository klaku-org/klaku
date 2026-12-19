import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/domain/field.dart';
import 'package:klaku_keyboard/src/domain/layout.dart';
import 'package:klaku_keyboard/src/domain/words.dart';

void main() {
  group('words', () {
    final words = Words(
      {'the': 222, 'they': 180, 'then': 170, 'there': 175, 'hello': 120, 'hell': 100, 'I': 200, 'Paris': 90},
      shortcuts: {'im': "I'm"},
    );

    test('the word itself first, then the commonest it begins', () {
      expect(words.suggest('the'), ['the', 'they', 'there']);
      expect(words.suggest('hel'), ['hello', 'hell']);
    });

    test('a shortcut, and a known spelling, over what was typed', () {
      expect(words.suggest('im').first, "I'm");
      expect(words.suggest('i').first, 'I');
      expect(words.suggest('paris'), ['Paris']);
    });

    test('a word one slip away', () {
      expect(words.suggest('hwllo'), ['hello']);
      expect(words.suggest('teh'), contains('the'));
      expect(words.suggest('hllo'), contains('hello'));
    });

    test('a typo ended is corrected to the word surely meant', () {
      expect(words.correction('teh'), 'the');
      expect(words.correction('Teh'), 'The');
      expect(words.correction('hwllo'), 'hello');
      expect(words.correction('im'), "I'm");
    });

    test('not a word known, a word begun, a short one, or one too close to call', () {
      expect(words.correction('the'), isNull);
      expect(words.correction('thw', own: {'thw': 140}), isNull);
      expect(words.correction('hel'), isNull);
      expect(words.correction('th'), isNull);
      // `thne` is two swapped from `then`, a letter over from `the`.
      expect(words.correction('thne'), isNull);
      // A key across the keyboard is no slip: `qello` is not `hello`.
      expect(words.correction('qello'), isNull);
    });

    test('to a word of one\'s own as to the list\'s', () {
      expect(words.correction('klsku', own: {'Klaku': 140}), 'Klaku');
    });

    test("in the typed word's case", () {
      expect(words.suggest('Th').first, 'The');
      expect(words.suggest('THE').first, 'THE');
    });

    test('nothing for nothing typed', () => expect(words.suggest(''), isEmpty));

    test('a list as the tool writes it', () {
      final parsed = Words.parse('the 222\nof 214\nim =I\'m\n');
      expect(parsed.contains('of'), isTrue);
      expect(parsed.suggest('im').first, "I'm");
    });

    test('the word being typed is the letters before the cursor', () {
      expect(wordBefore('Hello wor'), 'wor');
      expect(wordBefore("I don'"), "don'");
      expect(wordBefore('Hello '), '');
      expect(wordBefore('(hi'), 'hi');
      // A hyphen within a word is part of it; one standing alone is a dash.
      expect(wordBefore('an e-bi'), 'e-bi');
      expect(wordBefore('an e-'), 'e-');
      expect(wordBefore('well-known'), 'well-known');
      expect(wordBefore('this -'), '');
    });
  });

  test('a capital starts a sentence, a line, or the field', () {
    expect(startsCapital('', Caps.sentences), isTrue);
    expect(startsCapital('Hi. ', Caps.sentences), isTrue);
    expect(startsCapital('Hi.', Caps.sentences), isFalse);
    expect(startsCapital('Hi ', Caps.sentences), isFalse);
    expect(startsCapital('Hi\n', Caps.sentences), isTrue);
    expect(startsCapital('Ada ', Caps.words), isTrue);
    expect(startsCapital('', Caps.none), isFalse);
  });

  test('every row of every page spans the columns, and has room for an address', () {
    for (final page in KeyPage.values) {
      for (final field in [Field.prose, const Field(kind: FieldKind.email)]) {
        for (final row in rowsOf(page, field)) {
          expect(row.fold(0, (sum, key) => sum + key.span), columns, reason: '$page $row');
        }
      }
    }
    final email = rowsOf(KeyPage.letters, const Field(kind: FieldKind.email)).last;
    expect(email.whereType<Character>().map((c) => c.text), contains('@'));
  });
}
