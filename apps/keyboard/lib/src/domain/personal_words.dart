import 'dart:math' as math;

/// A word of the user's own that isn't in the keyboard's list: its spelling and
/// how many times it's been typed.
class PersonalWord {
  const PersonalWord(this.spelling, this.uses);

  final String spelling;
  final int uses;
}

/// The words the keyboard has learned from the user, each only when they chose
/// it: kept as typed over a correction or a suggestion, or added manually.
/// Keyed by their lowercase form.
class PersonalWords {
  const PersonalWords([this._words = const {}]);

  /// Parses the format [toJson] writes, or the older format, which counted
  /// every unknown word and learned it at two uses; words with fewer than two
  /// uses were never learned and are dropped.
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

  /// The learned words, alphabetically.
  List<String> get learned =>
      [for (final word in _words.values) word.spelling]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  bool knows(String word) => _words.containsKey(word.toLowerCase());

  /// The learned words with the frequency to suggest them by: as common as a
  /// fairly common word, rising with use.
  Map<String, int> get frequencies => {
    for (final word in _words.values) word.spelling: math.min(255, 130 + 10 * word.uses),
  };

  /// Records that the learned [word] was typed again, so it's suggested sooner.
  /// Set [atStart] when it started a sentence: its capital may not be part of
  /// its spelling, so the learned spelling is kept.
  PersonalWords used(String word, {bool atStart = false}) {
    final key = word.toLowerCase();
    final had = _words[key];
    if (had == null) return this;
    return PersonalWords({..._words, key: PersonalWord(atStart ? had.spelling : word, had.uses + 1)});
  }

  /// Learns [word] as spelled here. A word already learned keeps its use count.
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

/// Whether [word] can be learned: at least two letters, with apostrophes or
/// hyphens allowed inside.
bool isLearnable(String word) => _learnable.hasMatch(word);

final _learnable = RegExp(r"^\p{L}[\p{L}'-]*\p{L}$", unicode: true);
