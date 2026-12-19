import 'dart:math' as math;

import 'layout.dart';

/// The words the keyboard knows and how common each is, for suggesting words as
/// they're typed.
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

  /// Parses a word list in the format `tool/words.dart` writes: one `word
  /// frequency` per line, then one `typed =Written` line per shortcut.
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

  /// Up to [count] suggestions for [typed], most likely first: a shortcut (`im`
  /// → I'm), the word itself if known, words it's the start of, and words one
  /// slip away (a letter missed, one extra, one wrong, two swapped), which rank
  /// below an equally common completion. Each is returned in [typed]'s case:
  /// `Th` suggests `The`, and `THE` stays uppercase.
  ///
  /// [own] are the user's own words with their frequencies. They rank above any
  /// list word, completion or slip, except the typed word itself, since what
  /// you type yourself is more likely than what most people type.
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
    final ownByTyping = {
      for (final MapEntry(key: word, value: frequency) in own.entries) word.toLowerCase(): (word, frequency),
    };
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
    return [for (final word in ranked.take(count)) _inCaseOf(typed, word)];
  }

  /// How much less likely a word one slip away is than a completion.
  static const _slipCost = 30;

  /// The bonus that ranks the user's own words above list words (whose
  /// frequencies go up to 255) and below the typed word itself (500 and above).
  static const _ownFirst = 256;

  /// Every word longer than [prefix] that starts with it.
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

  /// What [typed] should be corrected to when finished, if anything: the word
  /// it was clearly meant to be.
  ///
  /// Returns null for a known word (from the list or [own]) or one too short to
  /// judge. Returns a shortcut's expansion for a non-word shortcut (`im` →
  /// I'm). Otherwise returns the most likely word one finger slip away (an
  /// adjacent key, two letters swapped, or in a longer word a letter missed or
  /// one extra), if it's a common word and clearly more likely than the
  /// runner-up. Never corrects to a word that [typed] is the start of, since
  /// the user may have shortened it on purpose.
  String? correction(String typed, {Map<String, int> own = const {}}) {
    final lower = typed.toLowerCase();
    final ownByTyping = {
      for (final MapEntry(key: word, value: frequency) in own.entries) word.toLowerCase(): (word, frequency),
    };
    if (lower.isEmpty || _frequency.containsKey(lower) || ownByTyping.containsKey(lower)) return null;
    if (_shortcuts[lower] case final shortcut?) return _inCaseOf(typed, shortcut);
    if (lower.length < _shortestCorrected) return null;

    // An apostrophe left out is no slip but a shortcut taken: `theyre` is
    // they're, though `there` is commoner and a letter over.
    for (var i = 1; i < lower.length; i++) {
      final apostrophe = "${lower.substring(0, i)}'${lower.substring(i)}";
      if ((_frequency[apostrophe] ?? 0) >= _commonEnough) return _inCaseOf(typed, _spelling[apostrophe]!);
    }

    final scores = <String, int>{};
    for (final (slip, beside) in _slipsBeside(lower)) {
      if (!beside || slip.startsWith(lower)) continue;
      // A short word a letter longer or shorter is as likely a word one
      // has not got as a slip: `thx`, `pls`.
      if (slip.length != lower.length && lower.length < _shortestResized) continue;
      final (String, int)? found =
          ownByTyping[slip] ?? (_frequency[slip] != null ? (_spelling[slip]!, _frequency[slip]!) : null);
      final cost = slip.length == lower.length ? 0 : _resizeCost;
      if (found case (final word, final frequency) when frequency - cost > (scores[word] ?? -1)) {
        scores[word] = frequency - cost;
      }
    }
    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (ranked.isEmpty || ranked.first.value < _commonEnough) return null;
    if (ranked.length > 1 && ranked.first.value - ranked[1].value < _clearlyLikelier) return null;
    return _inCaseOf(typed, ranked.first.key);
  }

  /// Shorter words are only corrected through shortcuts: two letters are one
  /// slip away from too many words to tell which was meant.
  static const _shortestCorrected = 3;

  /// How much less likely a missing or extra letter is than an adjacent key or
  /// a swap, which keep the word's length.
  static const _resizeCost = 40;

  /// Shorter words are only corrected to words of the same length.
  static const _shortestResized = 4;

  /// The minimum frequency of a correction target, on the list's 0–255 scale:
  /// roughly the 12,000 most common words, plus the user's own.
  static const _commonEnough = 100;

  /// How much more likely than the runner-up a word must be to be used as a
  /// correction.
  static const _clearlyLikelier = 20;

  /// Every string one slip away from [word].
  static Iterable<String> _slips(String word) => _slipsBeside(word).map((slip) => slip.$1);

  /// Every string one slip away from [word], and whether it's a plausible
  /// finger slip: everything except a key replaced by one far away on the
  /// keyboard.
  static Iterable<(String, bool)> _slipsBeside(String word) sync* {
    for (var i = 0; i <= word.length; i++) {
      final (head, tail) = (word.substring(0, i), word.substring(i));
      if (tail.isNotEmpty) yield (head + tail.substring(1), true);
      if (tail.length > 1) yield (head + tail[1] + tail[0] + tail.substring(2), true);
      for (final letter in _letters) {
        if (tail.isNotEmpty && tail[0] != letter) yield (head + letter + tail.substring(1), besideKey(tail[0], letter));
        yield (head + letter + tail, true);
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

/// The word being typed at the end of [before]: its letters and apostrophes
/// back to the last space or punctuation, including attached hyphens ("e-bi",
/// "e-"). A hyphen preceded by a space is a dash. Empty after a space.
String wordBefore(String before) => _word.firstMatch(before)?.group(0) ?? '';

final _word = RegExp(r"[\p{L}']+(?:-[\p{L}']*)*$", unicode: true);
