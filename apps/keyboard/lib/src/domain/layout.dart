import 'field.dart';

/// The keyboard's pages: letters, two pages of digits and symbols, and emoji (a
/// picker above a row of keys rather than a page of keys).
enum KeyPage { letters, symbols, more, emoji }

/// A key in the layout: what it does, and how many of the [columns] it spans.
sealed class Keycap {
  const Keycap(this.span);

  final int span;
}

/// Types [text]: a letter (uppercase when shifted), a digit or a symbol.
class Character extends Keycap {
  const Character(this.text, [super.span = 2]);

  final String text;
}

class Shift extends Keycap {
  const Shift() : super(3);
}

class Backspace extends Keycap {
  const Backspace() : super(3);
}

/// Switches to another page of keys, labelled [label], e.g. `?123` or `abc`.
class ToPage extends Keycap {
  const ToPage(this.page, this.label, [super.span = 3]);

  final KeyPage page;
  final String label;
}

class Space extends Keycap {
  const Space([super.span = 8]);
}

class EnterKey extends Keycap {
  const EnterKey() : super(3);
}

/// Half a key's width of empty space, at each end of the letters' second row.
class Gap extends Keycap {
  const Gap() : super(1);
}

/// The number of columns every row spans: ten keys of two columns each.
const columns = 20;

/// The rows of [page] for [field]. Email fields have `@` next to the space bar
/// and URL fields have `/`, where prose fields have a comma.
List<List<Keycap>> rowsOf(KeyPage page, Field field) {
  List<Keycap> chars(String keys) => [for (final c in keys.split(' ')) Character(c)];
  final beside = switch (field.kind) {
    FieldKind.email => '@',
    FieldKind.url => '/',
    _ => ',',
  };
  final foot = <Keycap>[
    page == KeyPage.letters ? const ToPage(KeyPage.symbols, '?123') : const ToPage(KeyPage.letters, 'abc'),
    const ToPage(KeyPage.emoji, '', 2),
    Character(page == KeyPage.more ? '<' : beside),
    const Space(),
    Character(page == KeyPage.more ? '>' : '.'),
    const EnterKey(),
  ];
  return switch (page) {
    KeyPage.letters => [
      chars('q w e r t y u i o p'),
      [const Gap(), ...chars('a s d f g h j k l'), const Gap()],
      [const Shift(), ...chars('z x c v b n m'), const Backspace()],
      foot,
    ],
    KeyPage.symbols => [
      chars('1 2 3 4 5 6 7 8 9 0'),
      chars(r'@ # $ _ & - + ( ) /'),
      [const ToPage(KeyPage.more, r'=\<'), ...chars('* " \' : ; ! ?'), const Backspace()],
      foot,
    ],
    KeyPage.more => [
      chars('~ ` | • √ π ÷ × ¶ ∆'),
      chars(r'£ ¢ € ¥ ^ ° = { } \'),
      [const ToPage(KeyPage.symbols, '?123'), ...chars('% © ® ™ ✓ [ ]'), const Backspace()],
      foot,
    ],
    // Under the picker: back to the letters, a space, and backspace.
    KeyPage.emoji => [
      [const ToPage(KeyPage.letters, 'abc'), const Space(14), const Backspace()],
    ],
  };
}

/// Whether letters [a] and [b] are adjacent keys, in the same row or touching
/// in the row above or below: the slips a finger makes on the letters page.
bool besideKey(String a, String b) {
  final (pa, pb) = (_letterCentres[a], _letterCentres[b]);
  if (pa == null || pb == null || a == b) return false;
  final (rows, across) = ((pa.$1 - pb.$1).abs(), (pa.$2 - pb.$2).abs());
  // A key is two columns wide: beside it in its row is two over, and a row
  // above or below is offset by half a key or more.
  return rows == 0 ? across == 2 : rows == 1 && across <= 2;
}

/// Each letter's row, and the column its key is centred on.
final Map<String, (int, int)> _letterCentres = {
  for (final (row, keys) in rowsOf(KeyPage.letters, Field.prose).indexed) ..._centres(row, keys),
};

Map<String, (int, int)> _centres(int row, List<Keycap> keys) {
  var column = 0;
  final centres = <String, (int, int)>{};
  for (final key in keys) {
    if (key is Character) centres[key.text] = (row, column + key.span ~/ 2);
    column += key.span;
  }
  return centres;
}
