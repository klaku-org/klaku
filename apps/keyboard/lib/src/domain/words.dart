import 'dart:math' as math;

/// The words the keyboard knows, and how common each is: what it suggests
/// from as a word is typed.
class Words {
  Words(Map<String, int> frequencies, {Map<String, String> shortcuts = const {}})
    : _shortcuts = {for (final MapEntry(:key, :value) in shortcuts.entries) key.toLowerCase(): value} {
    // A word by how it is typed, in lower case: the commonest spelling of it,
    // "I" for "i", "Paris" for "paris".
    for (final MapEntry(key: word, value: frequency) in frequencies.entries) {
      final typed = word.toLowerCase();
      if ((_frequency[typed] ?? -1) < frequency) {
        _frequency[typed] = frequency;
        _spelling[typed] = word;
      }
    }
    _sorted = _frequency.keys.toList()..sort();
  }

  /// A list as `tool/words.dart` writes it: `word frequency` a line, then
  /// `typed =Written` for each shortcut.
  factory Words.parse(String list) {
    final frequencies = <String, int>{};
    final shortcuts = <String, String>{};
    for (final line in list.split('\n')) {
      final space = line.lastIndexOf(' ');
      if (space <= 0) continue;
      final (word, rest) = (line.substring(0, space), line.substring(space + 1));
      if (rest.startsWith('=')) {
        shortcuts[word] = rest.substring(1);
      } else if (int.tryParse(rest) case final frequency?) {
        frequencies[word] = frequency;
      }
    }
    return Words(frequencies, shortcuts: shortcuts);
  }

  static final empty = Words(const {});

  final _frequency = <String, int>{};
  final _spelling = <String, String>{};
  final Map<String, String> _shortcuts;
  late final List<String> _sorted;

  bool contains(String word) => _frequency.containsKey(word.toLowerCase());

  /// Up to [count] words for [typed], the likeliest first: a shortcut
  /// (`im`, I'm), the word itself if known, words it begins, and words
  /// one slip away (a letter missed, one too many, one wrong, two swapped),
  /// which rank below a word as common that it begins. Each in [typed]'s
  /// case: `Th` suggests `The`, `THE` stays in capitals.
  ///
  /// [own] are words of one's own, with how common each is: they come
  /// before any of the list's, a word begun or one slip away, but for the
  /// word typed itself, as what one types oneself is likelier than what
  /// most people do.
  List<String> suggest(String typed, {int count = 3, Map<String, int> own = const {}}) {
    if (typed.isEmpty) return const [];
    final lower = typed.toLowerCase();
    final scores = <String, int>{};
    void consider(String word, int score) {
      if (score > (scores[word] ?? -1)) scores[word] = score;
    }

    if (_shortcuts[lower] case final shortcut?) consider(shortcut, 1000);
    if (_frequency[lower] case final frequency?) consider(_spelling[lower]!, 500 + frequency);
    for (final word in _beginning(lower)) {
      consider(_spelling[word]!, _frequency[word]!);
    }
    final ownByTyping = {for (final MapEntry(key: word, value: frequency) in own.entries) word.toLowerCase(): (word, frequency)};
    for (final MapEntry(key: typing, value: (word, frequency)) in ownByTyping.entries) {
      if (typing == lower) {
        consider(word, 500 + frequency);
      } else if (typing.startsWith(lower)) {
        consider(word, _ownFirst + frequency);
      }
    }
    if (lower.length > 1) {
      for (final slip in _slips(lower)) {
        if (_frequency[slip] case final frequency?) consider(_spelling[slip]!, frequency - _slipCost);
        if (ownByTyping[slip] case (final word, final frequency)) consider(word, _ownFirst + frequency - _slipCost);
      }
    }

    final ranked = scores.keys.toList()..sort((a, b) => scores[b]!.compareTo(scores[a]!));
    return [
      for (final word in ranked.take(count)) _inCaseOf(typed, word),
    ];
  }

  /// How much less likely a word one slip away is than one begun.
  static const _slipCost = 30;

  /// What puts one's own words above the list's, whose frequencies run to
  /// 255, and below the word typed, at 500 and over.
  static const _ownFirst = 256;

  /// Every word longer than [prefix] that begins with it.
  Iterable<String> _beginning(String prefix) sync* {
    var low = 0, high = _sorted.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (_sorted[mid].compareTo(prefix) < 0) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    for (var i = low; i < _sorted.length && _sorted[i].startsWith(prefix); i++) {
      if (_sorted[i].length > prefix.length) yield _sorted[i];
    }
  }

  /// Every string one slip from [word].
  static Iterable<String> _slips(String word) sync* {
    for (var i = 0; i <= word.length; i++) {
      final (head, tail) = (word.substring(0, i), word.substring(i));
      if (tail.isNotEmpty) yield head + tail.substring(1);
      if (tail.length > 1) yield head + tail[1] + tail[0] + tail.substring(2);
      for (final letter in _letters) {
        if (tail.isNotEmpty && tail[0] != letter) yield head + letter + tail.substring(1);
        yield head + letter + tail;
      }
    }
  }

  static final _letters = [...'abcdefghijklmnopqrstuvwxyz'.split(''), "'"];

  static String _inCaseOf(String typed, String word) {
    if (typed.length > 1 && typed == typed.toUpperCase() && typed != typed.toLowerCase()) return word.toUpperCase();
    if (typed[0] != typed[0].toLowerCase()) return word[0].toUpperCase() + word.substring(math.min(1, word.length));
    return word;
  }
}

/// The word [before] the cursor ends in, being typed: its letters and
/// apostrophes back to the last space or stop, and hyphens joined to them
/// ("e-bi", "e-"); a hyphen with a space before it is a dash. Empty after
/// a space.
String wordBefore(String before) => _word.firstMatch(before)?.group(0) ?? '';

final _word = RegExp(r"[\p{L}']+(?:-[\p{L}']*)*$", unicode: true);
