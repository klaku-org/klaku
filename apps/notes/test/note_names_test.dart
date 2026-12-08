import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/domain/note_names.dart';

void main() {
  test('a note is named for its title, a `# ` heading, without its markdown', () {
    expect(nameFor('# **Groceries**\nmilk'), 'Groceries');
    expect(nameFor('Groceries\nmilk'), isNull, reason: 'a first line is words, not a title');
    expect(nameFor('## Groceries'), isNull, reason: 'only the first level titles a note');
    expect(nameFor(''), isNull);
  });

  test('a note without a title is named for when it was first written', () {
    expect(untitledName(DateTime(2026, 12, 8, 14, 32)), 'Untitled 2026-12-08 14.32');
    expect(firstNameFor('Jane 07700 900123', DateTime(2026, 1, 2, 3, 4)), 'Untitled 2026-01-02 03.04');
    expect(firstNameFor('# Jane', DateTime(2026, 1, 2, 3, 4)), 'Jane');
  });

  test('what a file name or a link cannot hold is dropped', () {
    expect(nameFor(r'# a/b\c: d*?"<>| e'), 'abc d e');
    expect(nameFor('# see [[x]] #tag ^ref'), 'see x tag ref');
    expect(nameFor('# .hidden'), 'hidden');
    expect(nameFor('# ends with dots...'), 'ends with dots');
    expect(nameFor('# ${'x' * 300}'), hasLength(100));
  });

  test('a taken name gets a number', () {
    final taken = {'Groceries.md', 'Groceries 1.md'};
    expect(uniqueName('Groceries', '.md', taken.contains), 'Groceries 2.md');
    expect(uniqueName('Other', '.md', taken.contains), 'Other.md');
  });

  test('a file follows its title only if the app named it: for the title, or for its time', () {
    expect(followsTitle('Groceries.md', '# Groceries\nmilk'), isTrue);
    expect(followsTitle('Groceries 3.md', '# Groceries'), isTrue);
    expect(followsTitle('Groceries list.md', '# Groceries'), isFalse);
    expect(followsTitle('Groceries 2024.md', '# Groceries 2024'), isTrue);
    expect(followsTitle('My list.md', '# Shopping'), isFalse);
    expect(followsTitle('Untitled 2026-12-08 14.32.md', 'Jane'), isTrue, reason: 'waiting for a title');
    expect(followsTitle('Groceries.md', 'Groceries'), isFalse, reason: 'named by someone, for words that are no title');
  });

  test('a note is renamed only for a title, never for its words', () {
    expect(hasNameFor('Untitled 2026-12-08 14.32.md', 'Jane, call back'), isTrue);
    expect(hasNameFor('Untitled 2026-12-08 14.32.md', '# Jane'), isFalse);
    expect(hasNameFor('Jane.md', 'Jane, no title now'), isTrue);
  });

  test('legacy names are told from titles that look like them', () {
    expect(legacyName.hasMatch('20261204-120000-0a1b2.txt'), isTrue);
    expect(legacyName.hasMatch('20261204-120000-0a1b2.md'), isFalse);
    expect(legacyName.hasMatch('Meeting 2026.txt'), isFalse);
  });
}
