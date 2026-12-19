import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/ui/note/markdown_editing.dart';

/// Builds a value from a string with `|` marking a collapsed caret, or `[` and
/// `]` around a selection, e.g. `a [b] c`.
TextEditingValue v(String marked) {
  if (marked.contains('|')) {
    final at = marked.indexOf('|');
    return TextEditingValue(
      text: marked.replaceFirst('|', ''),
      selection: TextSelection.collapsed(offset: at),
    );
  }
  final start = marked.indexOf('[');
  final end = marked.indexOf(']') - 1;
  return TextEditingValue(
    text: marked.replaceFirst('[', '').replaceFirst(']', ''),
    selection: TextSelection(baseOffset: start, extentOffset: end),
  );
}

/// Formats [value] in the notation [v] parses.
String show(TextEditingValue value) {
  final s = value.selection;
  if (s.isCollapsed) return value.text.replaceRange(s.start, s.start, '|');
  return value.text.replaceRange(s.end, s.end, ']').replaceRange(s.start, s.start, '[');
}

/// The result of pressing Enter at the caret in [marked].
String enter(String marked) {
  final old = v(marked);
  final at = old.selection.start;
  final typed = TextEditingValue(
    text: old.text.replaceRange(old.selection.start, old.selection.end, '\n'),
    selection: TextSelection.collapsed(offset: at + 1),
  );
  return show(ContinueListsFormatter().formatEditUpdate(old, typed));
}

void main() {
  group('toggleWrap', () {
    test('wraps a selection, and unwraps it again', () {
      expect(show(toggleWrap(v('buy [milk] now'), '**')), 'buy **[milk]** now');
      expect(show(toggleWrap(v('buy **[milk]** now'), '**')), 'buy [milk] now');
      expect(show(toggleWrap(v('buy [**milk**] now'), '**')), 'buy [milk] now');
    });

    test('with nothing selected, an empty pair to type into', () {
      expect(show(toggleWrap(v('a |'), '**')), 'a **|**');
      expect(show(toggleWrap(v('a **|**'), '**')), 'a |');
    });

    test('italic and bold are told apart', () {
      expect(show(toggleWrap(v('**[x]**'), '*')), '***[x]***');
      expect(show(toggleWrap(v('***[x]***'), '*')), '**[x]**');
      expect(show(toggleWrap(v('***[x]***'), '**')), '*[x]*');
    });
  });

  test('toggleTask ticks and unticks', () {
    expect(toggleTask(v('- [ ] milk|'), 2).text, '- [x] milk');
    expect(toggleTask(v('- [X] milk|'), 2).text, '- [ ] milk');
  });

  group('Enter', () {
    test('carries a list on', () {
      expect(enter('- milk|'), '- milk\n- |');
      expect(enter('  * nested|'), '  * nested\n  * |');
      expect(enter('9. nine|'), '9. nine\n10. |');
      expect(enter('1) one|'), '1) one\n2) |');
    });

    test('starts the next task unticked', () {
      expect(enter('- [x] done|'), '- [x] done\n- [ ] |');
    });

    test('splits an item in the middle', () {
      expect(enter('- mi|lk'), '- mi\n- |lk');
    });

    test('ends the list on an empty item', () {
      expect(enter('- milk\n- |'), '- milk\n|');
      expect(enter('- milk\n- [ ] |'), '- milk\n|');
    });

    test('carries a quote on, and ends it the same way', () {
      expect(enter('> said|'), '> said\n> |');
      expect(enter('> said\n> |'), '> said\n|');
    });

    test('is only a newline elsewhere', () {
      expect(enter('plain|'), 'plain\n|');
      expect(enter('|- milk'), '\n|- milk');
      expect(enter('```\n- not a list|\n```'), '```\n- not a list\n|\n```');
    });
  });
}
