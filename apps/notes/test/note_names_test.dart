import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/domain/note_names.dart';

void main() {
  test('a note is named for its title, without its markdown', () {
    expect(nameFor('# **Groceries**\nmilk'), 'Groceries');
    expect(nameFor('- [ ] call Sam'), 'call Sam');
    expect(nameFor(''), 'Untitled');
  });

  test('what a file name or a link cannot hold is dropped', () {
    expect(nameFor(r'a/b\c: d*?"<>| e'), 'abc d e');
    expect(nameFor('see [[x]] #tag ^ref'), 'see x tag ref');
    expect(nameFor('.hidden'), 'hidden');
    expect(nameFor('ends with dots...'), 'ends with dots');
    expect(nameFor('x' * 300), hasLength(100));
  });

  test('a taken name gets a number', () {
    final taken = {'Groceries.md', 'Groceries 1.md'};
    expect(uniqueName('Groceries', '.md', taken.contains), 'Groceries 2.md');
    expect(uniqueName('Other', '.md', taken.contains), 'Other.md');
  });

  test('a file is named for its title only if its name is the title', () {
    expect(isNamedForTitle('Groceries.md', 'Groceries\nmilk'), isTrue);
    expect(isNamedForTitle('Groceries 3.md', 'Groceries'), isTrue);
    expect(isNamedForTitle('Groceries list.md', 'Groceries'), isFalse);
    expect(isNamedForTitle('Groceries 2024.md', 'Groceries 2024'), isTrue);
    expect(isNamedForTitle('My list.md', 'Shopping'), isFalse);
  });

  test('legacy names are told from titles that look like them', () {
    expect(legacyName.hasMatch('20261204-120000-0a1b2.txt'), isTrue);
    expect(legacyName.hasMatch('20261204-120000-0a1b2.md'), isFalse);
    expect(legacyName.hasMatch('Meeting 2026.txt'), isFalse);
  });
}
