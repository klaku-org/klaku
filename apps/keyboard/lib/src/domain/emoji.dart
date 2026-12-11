/// An emoji, as Unicode names it: what it types, the version of Unicode's
/// emoji it came in, and, for a person or a hand, it in each of the five
/// skin tones.
class Emoji {
  const Emoji(this.text, this.name, {this.version = 0, this.tones = const []});

  final String text;

  /// Its CLDR name, "waving hand": what a screen reader says.
  final String name;

  final double version;
  final List<Emoji> tones;

  @override
  String toString() => text;
}

/// Unicode's groups of emoji, in its order: "Smileys & Emotion", "Flags".
class EmojiGroup {
  const EmojiGroup(this.name, this.emoji);

  final String name;
  final List<Emoji> emoji;

  /// Only the emoji, and tones, a system that draws up to [version] can.
  EmojiGroup upTo(double version) => EmojiGroup(name, [
    for (final e in emoji)
      if (e.version <= version)
        Emoji(e.text, e.name, version: e.version, tones: e.tones.every((t) => t.version <= version) ? e.tones : const []),
  ]);
}

/// The groups in a list as `tool/emoji.dart` writes it.
List<EmojiGroup> parseEmoji(String list) {
  final groups = <EmojiGroup>[];
  for (final line in list.split('\n')) {
    final fields = line.split('\t');
    if (fields case ['#', final name]) {
      groups.add(EmojiGroup(name, []));
    } else if (fields case [final text, final version, final name, ...final rest] when groups.isNotEmpty) {
      groups.last.emoji.add(Emoji(text, name, version: double.parse(version), tones: [
        if (rest case [final tones])
          for (final (i, tone) in tones.split(',').indexed)
            if (tone.split(' ') case [final toneText, final toneVersion])
              Emoji(toneText, '$name, ${_toneNames[i]}', version: double.parse(toneVersion)),
      ]));
    }
  }
  return groups;
}

const _toneNames = ['light skin tone', 'medium-light skin tone', 'medium skin tone', 'medium-dark skin tone', 'dark skin tone'];
