/// The kind of input a field expects, which decides which keys the keyboard
/// opens on.
enum FieldKind { text, number, phone, email, url, password }

/// Where a field starts letters in capitals; mirrors Android's caps modes.
enum Caps { none, characters, words, sentences }

/// What Enter does in a field, which decides what the Enter key shows.
enum Enter { newline, enter, go, search, send, next, previous, done }

/// The field being typed into, as described by the platform.
class Field {
  const Field({this.kind = FieldKind.text, this.caps = Caps.none, this.enter = Enter.enter, this.suggests = true});

  /// A free-text field, like a note: sentence capitalization, and Enter starts
  /// a new line.
  static const prose = Field(caps: Caps.sentences, enter: Enter.newline);

  final FieldKind kind;
  final Caps caps;
  final Enter enter;

  /// Whether words are suggested while typing. False for passwords and fields
  /// that opt out.
  final bool suggests;

  /// Whether the field opens on the digits page instead of the letters.
  bool get numeric => kind == FieldKind.number || kind == FieldKind.phone;

  @override
  bool operator ==(Object other) =>
      other is Field && other.kind == kind && other.caps == caps && other.enter == enter && other.suggests == suggests;

  @override
  int get hashCode => Object.hash(kind, caps, enter, suggests);

  @override
  String toString() => 'Field($kind, $caps, $enter, suggests: $suggests)';
}

/// Whether the next letter typed after [before] should be a capital, in a field
/// with caps mode [caps]: at the start, after a new line, or at a new sentence
/// after `. `, `! ` or `? `.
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
