import 'dart:async';

import 'package:characters/characters.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/repositories/personal_words_store.dart';
import '../../data/services/text_input.dart';
import '../../domain/emoji.dart';
import '../../domain/field.dart';
import '../../domain/layout.dart';
import '../../domain/personal_words.dart';
import '../../domain/words.dart';
import 'keyboard_state.dart';

/// The keyboard: which keys it shows, shifted or not, the words it
/// suggests, and what each key writes to the field.
///
/// It keeps the text before the cursor as it writes, to suggest from and
/// to know where a sentence starts, and takes the platform's word for it
/// whenever the cursor moves.
class KeyboardViewModel extends ChangeNotifier {
  KeyboardViewModel({required this.input, Future<Words>? words, Future<List<EmojiGroup>>? emoji, this.personal}) {
    _events = input.events.listen(_heard);
    personal?.addListener(_ownChanged);
    words?.then((words) {
      _words = words;
      _wordsRead = true;
      _suggest();
      notifyListeners();
    });
    emoji?.then((groups) async {
      final version = await input.emojiVersion();
      _emoji = [for (final group in groups) group.upTo(version)];
      notifyListeners();
    });
  }

  final TextInput input;
  late final StreamSubscription<InputEvent> _events;
  Words _words = Words.empty;

  /// Whether the list is read: till then every word would look new.
  bool _wordsRead = false;

  /// The words learned from the person typing, if the keyboard keeps them.
  final PersonalWordsStore? personal;

  /// A word of one's own, held in the suggestions, asked whether to forget.
  String? get forgetting => _forgetting;
  String? _forgetting;

  Field get field => _field;
  Field _field = Field.prose;

  KeyPage get page => _page;
  KeyPage _page = KeyPage.letters;

  ShiftState get shift => _shift;
  ShiftState _shift = ShiftState.off;

  /// Words for the one being typed, likeliest first.
  List<String> get suggestions => _suggestions;
  List<String> _suggestions = const [];

  List<List<Keycap>> get rows => rowsOf(_page, _field);

  /// Unicode's groups of emoji, those the system draws.
  List<EmojiGroup> get emoji => _emoji;
  List<EmojiGroup> _emoji = const [];

  /// The emoji typed last, the latest first, as many as two rows of the
  /// picker hold. Kept while the keyboard runs, and no longer.
  List<Emoji> get recent => _recent;
  List<Emoji> _recent = const [];
  static const recentCount = 20;

  /// The skin tone last chosen for each emoji that has them, by its text.
  final _tones = <String, Emoji>{};

  /// What the keyboard shows now, for the view to draw.
  KeyboardState get state => KeyboardState(
        field: _field,
        page: _page,
        shift: _shift,
        suggestions: _suggestions,
        own: {for (final word in _suggestions) if (isOwn(word)) word},
        forgetting: _forgetting,
        emoji: _emoji,
        recent: _recent,
        tones: Map.unmodifiable(_tones),
      );

  /// The text before the cursor, as last known.
  String _before = '';

  /// Shift pressed since the last thing was written: it holds, whatever a
  /// new sentence would have it.
  bool _shiftChosen = false;

  /// When shift and the space bar were last pressed, for a double press.
  DateTime? _lastShift;
  DateTime? _lastSpace;

  /// Whether the last thing written is the space put after a word chosen,
  /// which a stop typed next takes the place of: "word. ", not "word .".
  bool _spaced = false;

  /// Two presses of shift or of the space bar as close as this are a
  /// double press: shift locked, a sentence ended.
  static const doublePress = KMotion.doublePress;

  void _heard(InputEvent event) {
    switch (event) {
      case FieldStarted(:final field, :final before):
        // Read again: the app may have added or deleted words since.
        personal?.load();
        _field = field;
        _forgetting = null;
        _page = field.numeric ? KeyPage.symbols : KeyPage.letters;
        _shift = ShiftState.off;
        _forget();
        _moved(before);
      case CursorMoved(:final before):
        if (before == _before) return;
        // Moved by something other than the keyboard: what was just typed
        // is no longer just before the cursor.
        _forget();
        _moved(before);
    }
  }

  void _forget() {
    _shiftChosen = false;
    _spaced = false;
    _lastSpace = null;
  }

  /// The text before the cursor is now [before]: shift set for a sentence
  /// or word starting there, and words suggested for the one being typed.
  void _moved(String before) {
    _before = before;
    if (!_shiftChosen && _shift != ShiftState.locked) {
      _shift = startsCapital(before, _field.caps) ? ShiftState.once : ShiftState.off;
    }
    _suggest();
    notifyListeners();
  }

  void _suggest() {
    _suggestions = _field.suggests && _page == KeyPage.letters
        ? _words.suggest(wordBefore(_before), own: personal?.words.frequencies ?? const {})
        : const [];
  }

  void _write(String text, {int replacing = 0}) {
    if (replacing == 0 && text.isNotEmpty && !_wordCharacter.hasMatch(text[0])) _finishWord();
    _forgetting = null;
    unawaited(input.write(text, replacing: replacing));
    _forget();
    if (_shift == ShiftState.once) _shift = ShiftState.off;
    _moved(_before.substring(0, _before.length - replacing) + text);
  }

  static final _wordCharacter = RegExp(r"[\p{L}'-]", unicode: true);

  /// The word before the cursor typed to its end: one not in the list is
  /// counted toward learning it, but never in a password or a field that
  /// asks for no suggestions.
  void _finishWord() {
    final personal = this.personal;
    if (personal == null || !_wordsRead || !_field.suggests) return;
    final word = wordBefore(_before);
    if (!isLearnable(word) || _words.contains(word)) return;
    final start = _before.substring(0, _before.length - word.length);
    personal.typed(word, atStart: startsCapital(start, Caps.sentences));
  }

  void _ownChanged() {
    _suggest();
    notifyListeners();
  }

  /// A character key: a letter, in a capital while shifted, or a digit or
  /// symbol.
  void type(String character) {
    input.tap();
    final text = _shift != ShiftState.off && _page == KeyPage.letters ? character.toUpperCase() : character;
    if (_spaced && _stops.contains(text) && _before.endsWith(' ')) {
      _write('$text ', replacing: 1);
      return;
    }
    _write(text);
  }

  static const _stops = '.,?!:;';

  void space() {
    input.tap();
    final now = clock.now();
    final last = _lastSpace;
    // Two spaces after a word end a sentence, in prose.
    if (_field.kind == FieldKind.text && last != null && now.difference(last) < doublePress && _wordThenSpace.hasMatch(_before)) {
      _write('. ', replacing: 1);
      return;
    }
    _write(' ');
    _lastSpace = now;
    // A space after a symbol goes back to the letters.
    if ((_page == KeyPage.symbols || _page == KeyPage.more) && !_field.numeric) {
      _page = KeyPage.letters;
      _suggest();
      notifyListeners();
    }
  }

  static final _wordThenSpace = RegExp(r'[\p{L}\p{N}] $', unicode: true);

  void backspace() {
    input.tap();
    unawaited(input.backspace());
    _forget();
    _moved(_before.characters.skipLast(1).string);
  }

  void enter() {
    input.tap();
    if (_field.enter == Enter.newline) return _write('\n');
    _finishWord();
    unawaited(input.enter());
  }

  /// Shift pressed: on for a letter, off again, or, pressed twice quickly,
  /// locked on.
  void pressShift() {
    input.tap();
    final now = clock.now();
    final last = _lastShift;
    final twice = last != null && now.difference(last) < doublePress;
    _shift = switch (_shift) {
      ShiftState.off => ShiftState.once,
      ShiftState.once when twice => ShiftState.locked,
      _ => ShiftState.off,
    };
    _lastShift = now;
    _shiftChosen = true;
    notifyListeners();
  }

  void turnTo(KeyPage page) {
    input.tap();
    _page = page;
    _suggest();
    notifyListeners();
  }

  /// [emoji] as the picker shows it: in the skin tone last chosen for it.
  Emoji shown(Emoji emoji) => _tones[emoji.text] ?? emoji;

  /// An emoji pressed, or one of [of]'s tones chosen, which [of] is shown
  /// in from then on.
  void typeEmoji(Emoji emoji, {Emoji? of}) {
    input.tap();
    if (of != null) _tones[of.text] = emoji;
    _recent = [emoji, ..._recent.where((e) => e.text != emoji.text)].take(recentCount).toList();
    _write(emoji.text);
  }

  /// A suggestion chosen: the word being typed becomes it, and a space
  /// follows.
  void choose(String word) {
    input.tap();
    _write('$word ', replacing: wordBefore(_before).length);
    _spaced = true;
  }

  /// Whether [word] is one learned from the person typing, which they may
  /// ask the keyboard to forget.
  bool isOwn(String word) => personal?.words.knows(word) ?? false;

  /// A word of one's own held in the suggestions: asks whether to forget it.
  void askToForget(String word) {
    _forgetting = word;
    notifyListeners();
  }

  /// The word asked about forgotten, or kept.
  void answerForget({required bool forget}) {
    if (_forgetting case final word? when forget) personal?.forget(word);
    _forgetting = null;
    notifyListeners();
  }

  void chooseKeyboard() => input.chooseKeyboard();

  double? _height;

  /// The keyboard was drawn [height] tall: the platform is told when that
  /// changes, to give it the room.
  void drawnAt(double height) {
    if (height == _height) return;
    _height = height;
    input.heightIs(height);
  }

  @override
  void dispose() {
    personal?.removeListener(_ownChanged);
    _events.cancel();
    super.dispose();
  }
}
