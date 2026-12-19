import 'dart:math' as math;

/// A word of one's own, not in the keyboard's list: how it is spelled, and
/// how many times it has been written.
class PersonalWord {
  const PersonalWord(this.spelling, this.uses);

  final String spelling;
  final int uses;
}

/// The words the keyboard has learned from the person typing, each when
/// they said so: kept as typed over a correction or a suggestion, or added
/// by hand. Kept by how it is typed, in lower case.
class PersonalWords {
  const PersonalWords([this._words = const {}]);

  /// Read from [toJson]'s, or from a file of before, which counted every
  /// word not in the list and learned one at two: those under two were
  /// never learned, and are left behind.
  factory PersonalWords.fromJson(Object? json) {
    if (json is! Map) return const PersonalWords();
    final (words, least) = json['learned'] is Map ? (json['learned'] as Map, 1) : (json['words'], 2);
    if (words is! Map) return const PersonalWords();
    return PersonalWords({
      for (final MapEntry(:key, :value) in words.entries)
        if (key is String &&
            value is Map &&
            value['spelling'] is String &&
            value['uses'] is int &&
            (value['uses'] as int) >= least)
          key: PersonalWord(value['spelling'] as String, value['uses'] as int),
    });
  }

  final Map<String, PersonalWord> _words;

  /// The words learned, A to Z.
  List<String> get learned =>
      [for (final word in _words.values) word.spelling]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  bool knows(String word) => _words.containsKey(word.toLowerCase());

  /// The words learned, and how common each is to suggest it by: as common
  /// as a fairly common word, more so the more it is used.
  Map<String, int> get frequencies => {
    for (final word in _words.values) word.spelling: math.min(255, 130 + 10 * word.uses),
  };

  /// [word], one learned, written again: suggested sooner. [atStart] where
  /// it started a sentence, so its capital may not be its own, and the
  /// spelling learned is kept.
  PersonalWords used(String word, {bool atStart = false}) {
    final key = word.toLowerCase();
    final had = _words[key];
    if (had == null) return this;
    return PersonalWords({..._words, key: PersonalWord(atStart ? had.spelling : word, had.uses + 1)});
  }

  /// [word] learned, as spelled here; one learned already keeps its uses.
  PersonalWords add(String word) {
    final key = word.toLowerCase();
    return PersonalWords({..._words, key: PersonalWord(word, _words[key]?.uses ?? 1)});
  }

  PersonalWords forget(String word) => PersonalWords({..._words}..remove(word.toLowerCase()));

  Object toJson() => {
    'learned': {
      for (final MapEntry(:key, value: word) in _words.entries) key: {'spelling': word.spelling, 'uses': word.uses},
    },
  };
}

/// Whether [word] is one a keyboard could learn: letters, with an
/// apostrophe or hyphen within, at least two of them.
bool isLearnable(String word) => _learnable.hasMatch(word);

final _learnable = RegExp(r"^\p{L}[\p{L}'-]*\p{L}$", unicode: true);
