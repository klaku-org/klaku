/// What is typed into a field, which sets the keys the keyboard opens on.
enum FieldKind { text, number, phone, email, url, password }

/// Where a field starts its letters in capitals: Android's caps modes.
enum Caps { none, characters, words, sentences }

/// What enter does in a field, which sets what its key shows.
enum Enter { newline, enter, go, search, send, next, previous, done }

/// The field being typed into, as the platform describes it.
class Field {
  const Field({this.kind = FieldKind.text, this.caps = Caps.none, this.enter = Enter.enter, this.suggests = true});

  /// A field to write in, as a note's is: sentences, and enter starts a line.
  static const prose = Field(caps: Caps.sentences, enter: Enter.newline);

  final FieldKind kind;
  final Caps caps;
  final Enter enter;

  /// Whether words are suggested as they are typed: not in a password, or
  /// a field that asks for none.
  final bool suggests;

  /// Whether the field opens on the digits rather than the letters.
  bool get numeric => kind == FieldKind.number || kind == FieldKind.phone;

  @override
  bool operator ==(Object other) =>
      other is Field && other.kind == kind && other.caps == caps && other.enter == enter && other.suggests == suggests;

  @override
  int get hashCode => Object.hash(kind, caps, enter, suggests);

  @override
  String toString() => 'Field($kind, $caps, $enter, suggests: $suggests)';
}

/// Whether the next letter typed after [before] starts in a capital, in a
/// field whose caps are [caps]: a new sentence after `. `, `! ` or `? `, or
/// a new line, or at the start.
bool startsCapital(String before, Caps caps) {
  switch (caps) {
    case Caps.none:
      return false;
    case Caps.characters:
      return true;
    case Caps.words:
      return before.isEmpty || _space.hasMatch(before[before.length - 1]);
    case Caps.sentences:
      final trimmed = before.trimRight();
      if (trimmed.isEmpty || before.endsWith('\n')) return true;
      return trimmed.length < before.length && '.!?'.contains(trimmed[trimmed.length - 1]);
  }
}

final _space = RegExp(r'\s');
