import 'dart:math' as math;

/// A word of one's own, not in the keyboard's list: how it is spelled, and
/// how many times it has been typed to its end.
class PersonalWord {
  const PersonalWord(this.spelling, this.uses);

  final String spelling;
  final int uses;
}

/// The words the keyboard has learned from the person typing: a word not in
/// its list is learned once typed to its end [learnAt] times, or at once
/// when added by hand. Kept by how it is typed, in lower case.
class PersonalWords {
  const PersonalWords([this._words = const {}]);

  factory PersonalWords.fromJson(Object? json) {
    final words = json is Map ? json['words'] : null;
    if (words is! Map) return const PersonalWords();
    return PersonalWords({
      for (final MapEntry(:key, :value) in words.entries)
        if (key is String && value is Map && value['spelling'] is String && value['uses'] is int)
          key: PersonalWord(value['spelling'] as String, value['uses'] as int),
    });
  }

  final Map<String, PersonalWord> _words;

  /// Typed to its end this many times, a word is learned: once is as likely
  /// a slip as a word.
  static const learnAt = 2;

  /// The words learned, A to Z.
  List<String> get learned => [
    for (final word in _words.values)
      if (word.uses >= learnAt) word.spelling,
  ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  bool knows(String word) => (_words[word.toLowerCase()]?.uses ?? 0) >= learnAt;

  /// The words learned, and how common each is to suggest it by: as common
  /// as a fairly common word, more so the more it is used.
  Map<String, int> get frequencies => {
    for (final word in _words.values)
      if (word.uses >= learnAt) word.spelling: math.min(255, 120 + 10 * word.uses),
  };

  /// [word] typed to its end; [atStart] where it started a sentence, so its
  /// capital may not be its own, and a spelling typed elsewhere is kept.
  PersonalWords typed(String word, {bool atStart = false}) {
    final key = word.toLowerCase();
    final had = _words[key];
    final spelling = had != null && atStart ? had.spelling : word;
    return PersonalWords({..._words, key: PersonalWord(spelling, (had?.uses ?? 0) + 1)});
  }

  /// [word] added by hand: learned at once.
  PersonalWords add(String word) {
    final key = word.toLowerCase();
    return PersonalWords({..._words, key: PersonalWord(word, math.max(learnAt, _words[key]?.uses ?? 0))});
  }

  PersonalWords forget(String word) => PersonalWords({..._words}..remove(word.toLowerCase()));

  Object toJson() => {
    'words': {
      for (final MapEntry(:key, value: word) in _words.entries) key: {'spelling': word.spelling, 'uses': word.uses},
    },
  };
}

/// Whether [word] is one a keyboard could learn: letters, with an
/// apostrophe or hyphen within, at least two of them.
bool isLearnable(String word) => _learnable.hasMatch(word);

final _learnable = RegExp(r"^\p{L}[\p{L}'-]*\p{L}$", unicode: true);
