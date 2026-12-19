import 'dart:async';

import 'package:characters/characters.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/repositories/personal_words_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../data/services/text_input.dart';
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
  KeyboardViewModel({
    required this.input,
    Future<Words>? words,
    Future<List<KEmojiGroup>>? emoji,
    this.personal,
    this.settings,
  }) {
    _events = input.events.listen(_heard);
    personal?.addListener(_keptChanged);
    settings?.addListener(_keptChanged);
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

  /// Whether it corrects a word as it is ended; it does without them.
  final SettingsStore? settings;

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

  /// The word being typed, not one known: offered as typed, to keep and
  /// learn.
  String? get typed => _typed;
  String? _typed;

  /// What the word being typed becomes when ended, if it is corrected:
  /// first of [suggestions].
  String? get correction => _correction;
  String? _correction;

  /// The last word corrected, while the correction and the stop after it
  /// are the last thing written: backspace puts back what was typed.
  ({String typed, String written})? _corrected;

  List<List<Keycap>> get rows => rowsOf(_page, _field);

  /// Unicode's groups of emoji, those the system draws.
  List<KEmojiGroup> get emoji => _emoji;
  List<KEmojiGroup> _emoji = const [];

  /// The emoji typed last, the latest first, as many as two rows of the
  /// picker hold. Kept while the keyboard runs, and no longer.
  List<KEmoji> get recent => _chosen.recent;
  static const recentCount = 20;

  /// The emoji typed last, and the skin tone last chosen for each.
  final _chosen = KEmojiMemory(count: recentCount);

  /// What the keyboard shows now, for the view to draw.
  KeyboardState get state => KeyboardState(
    field: _field,
    page: _page,
    shift: _shift,
    suggestions: _suggestions,
    typed: _typed,
    correction: _correction,
    own: {
      for (final word in _suggestions)
        if (isOwn(word)) word,
    },
    forgetting: _forgetting,
    emoji: _emoji,
    recent: _chosen.recent,
    tones: _chosen.tones,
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
        settings?.load();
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
    _corrected = null;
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

  /// Words for the one being typed; one not known offered as typed; and
  /// what it is corrected to, if it is, put first.
  void _suggest() {
    _typed = null;
    _correction = null;
    // Not under the emoji, where the strip is not drawn: what space does
    // to a word is shown before it is done.
    if (!_field.suggests || _page == KeyPage.emoji) {
      _suggestions = const [];
      return;
    }
    final word = wordBefore(_before);
    final own = personal?.words.frequencies ?? const <String, int>{};
    final known = _words.contains(word) || (personal?.words.knows(word) ?? false);
    if (_wordsRead && !known && isLearnable(word)) _typed = word;
    if (_corrects(word)) _correction = _words.correction(word, own: own);
    final words = _words.suggest(word, own: own);
    _suggestions = [
      ?_correction,
      for (final w in words)
        if (w != _correction) w,
    ].take(_typed == null ? 3 : 2).toList();
  }

  /// Whether [word], ended, may be corrected: with the setting on, in a
  /// field of words, and not a name, which a capital in mid-sentence or
  /// capitals throughout say it may be.
  bool _corrects(String word) {
    if (!_wordsRead || !(settings?.autocorrect ?? true) || _field.kind != FieldKind.text || word.isEmpty) return false;
    if (word == word.toLowerCase()) return true;
    final start = _before.substring(0, _before.length - word.length);
    return word.substring(1) == word.substring(1).toLowerCase() && startsCapital(start, Caps.sentences);
  }

  void _write(String text, {int replacing = 0}) {
    ({String typed, String written})? corrected;
    if (replacing == 0 && text.isNotEmpty && !_wordCharacter.hasMatch(text[0])) {
      final word = wordBefore(_before);
      if (_correction case final correction?) {
        replacing = word.length;
        text = '$correction$text';
        corrected = (typed: word, written: text);
      } else {
        _used(word);
      }
    }
    _forgetting = null;
    unawaited(input.write(text, replacing: replacing));
    _forget();
    _corrected = corrected;
    if (_shift == ShiftState.once) _shift = ShiftState.off;
    _moved(_before.substring(0, _before.length - replacing) + text);
  }

  static final _wordCharacter = RegExp(r"[\p{L}'-]", unicode: true);

  /// [word], before the cursor, ended: one learned is counted, to suggest
  /// it sooner, but never in a password or a field that asks for no
  /// suggestions.
  void _used(String word) {
    final personal = this.personal;
    if (personal == null || !_field.suggests || !personal.words.knows(word)) return;
    final start = _before.substring(0, _before.length - word.length);
    personal.used(word, atStart: startsCapital(start, Caps.sentences));
  }

  /// [word] kept as typed, over a correction or a suggestion: learned, but
  /// never in a password or a field that asks for no suggestions.
  void _learn(String word) {
    if (_field.suggests && isLearnable(word)) personal?.add(word);
  }

  void _keptChanged() {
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
    if (_field.kind == FieldKind.text &&
        last != null &&
        now.difference(last) < doublePress &&
        _wordThenSpace.hasMatch(_before)) {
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

  /// Backspace: the last character taken back, or, straight after a word
  /// corrected, the word as typed put back, and learned.
  void backspace() {
    input.tap();
    if (_corrected case (:final typed, :final written) when _before.endsWith(written)) {
      _write('$typed${_stopAfter(written)}', replacing: written.length);
      _learn(typed);
      return;
    }
    unawaited(input.backspace());
    _forget();
    _moved(_before.characters.skipLast(1).string);
  }

  /// What follows the word at the start of [written]: the stop it was
  /// ended by.
  static String _stopAfter(String written) => written.substring(written.indexOf(RegExp(r"[^\p{L}'-]", unicode: true)));

  /// Enter: a new line, or the field's own action, the word before it
  /// corrected first.
  void enter() {
    input.tap();
    if (_field.enter == Enter.newline) return _write('\n');
    final word = wordBefore(_before);
    if (_correction case final correction?) {
      _write(correction, replacing: word.length);
    } else {
      _used(word);
    }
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
  KEmoji shown(KEmoji emoji) => _chosen.shown(emoji);

  /// An emoji pressed, or one of [of]'s tones chosen, which [of] is shown
  /// in from then on.
  void typeEmoji(KEmoji emoji, {KEmoji? of}) {
    input.tap();
    _chosen.chose(emoji, of: of);
    _write(emoji.text);
  }

  /// A suggestion chosen: the word being typed becomes it, and a space
  /// follows. The word as typed, chosen, is kept so, and learned.
  void choose(String word) {
    input.tap();
    if (word == _typed) _learn(word);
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
    personal?.removeListener(_keptChanged);
    settings?.removeListener(_keptChanged);
    _events.cancel();
    _chosen.dispose();
    super.dispose();
  }
}
