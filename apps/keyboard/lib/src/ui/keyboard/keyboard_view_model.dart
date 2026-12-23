import 'dart:async';

import 'package:characters/characters.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../data/repositories/keyboard_prefs.dart';
import '../../data/repositories/personal_words_store.dart';
import '../../data/services/text_input.dart';
import '../../domain/field.dart';
import '../../domain/layout.dart';
import '../../domain/personal_words.dart';
import '../../domain/words.dart';
import 'keyboard_state.dart';

/// The keyboard's logic: which keys it shows and whether they're shifted, the
/// words it suggests, and what each key writes to the field.
///
/// It tracks the text before the cursor as it writes, to suggest words and
/// detect sentence starts, and takes the platform's version whenever the cursor
/// moves.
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
    settings?.watch(KeyboardPrefs.autocorrect).addListener(_keptChanged);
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

  /// Whether the word list has loaded. Until then every word would look
  /// unknown.
  bool _wordsRead = false;

  /// The words learned from the user's typing, if this keyboard keeps them.
  final PersonalWordsStore? personal;

  /// The settings, which control autocorrect. Without them autocorrect is on.
  final Prefs? settings;

  /// A learned word long-pressed in the suggestions, pending confirmation to
  /// forget it.
  String? get forgetting => _forgetting;
  String? _forgetting;

  Field get field => _field;
  Field _field = Field.prose;

  KeyPage get page => _page;
  KeyPage _page = KeyPage.letters;

  ShiftState get shift => _shift;
  ShiftState _shift = ShiftState.off;

  /// Suggestions for the word being typed, most likely first.
  List<String> get suggestions => _suggestions;
  List<String> _suggestions = const [];

  /// The word being typed, if it isn't a known word: offered as typed so it can
  /// be kept and learned.
  String? get typed => _typed;
  String? _typed;

  /// What the word being typed becomes when finished, if it'll be corrected:
  /// the first of [suggestions].
  String? get correction => _correction;
  String? _correction;

  /// The last autocorrection, while it and the punctuation after it are the
  /// last thing written, so backspace can restore what was typed.
  ({String typed, String written})? _corrected;

  List<List<Keycap>> get rows => rowsOf(_page, _field);

  /// Unicode's emoji groups, limited to emoji the system can draw.
  List<KEmojiGroup> get emoji => _emoji;
  List<KEmojiGroup> _emoji = const [];

  /// Recently typed emoji, most recent first, up to two rows of the picker.
  /// Kept only while the keyboard is running.
  List<KEmoji> get recent => _chosen.recent;
  static const recentCount = 20;

  /// Recently typed emoji, and the last skin tone chosen for each.
  final _chosen = KEmojiMemory(count: recentCount);

  /// The current state, for the view to draw.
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

  /// Whether the user pressed shift since the last write. If so, it overrides
  /// automatic sentence capitalization.
  bool _shiftChosen = false;

  /// When shift and the space bar were last pressed, to detect double presses.
  DateTime? _lastShift;
  DateTime? _lastSpace;

  /// Whether the last thing written is the space added after a chosen word,
  /// which punctuation typed next replaces, giving "word. " rather than "word
  /// .".
  bool _spaced = false;

  /// Two presses of shift or space within this interval count as a double
  /// press: shift locks, or a sentence ends.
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

  /// Updates for new text before the cursor: sets shift for a sentence or word
  /// starting there, and suggests words for the one being typed.
  void _moved(String before) {
    _before = before;
    if (!_shiftChosen && _shift != ShiftState.locked) {
      _shift = startsCapital(before, _field.caps) ? ShiftState.once : ShiftState.off;
    }
    _suggest();
    notifyListeners();
  }

  /// Computes suggestions for the word being typed: an unknown word is offered
  /// as typed, and the correction, if any, goes first.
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

  /// Whether [word] may be autocorrected when finished: autocorrect must be on
  /// and the field must be a text field, and the word must not look like a name
  /// (a capital mid-sentence, or all capitals).
  bool _corrects(String word) {
    final on = settings?.get(KeyboardPrefs.autocorrect) ?? true;
    if (!_wordsRead || !on || _field.kind != FieldKind.text || word.isEmpty) return false;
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

  /// Records that [word] was finished, so a learned word is suggested sooner.
  /// Never in a password or a field that opts out of suggestions.
  void _used(String word) {
    final personal = this.personal;
    if (personal == null || !_field.suggests || !personal.words.knows(word)) return;
    final start = _before.substring(0, _before.length - word.length);
    personal.used(word, atStart: startsCapital(start, Caps.sentences));
  }

  /// Learns [word] because the user kept it as typed over a correction or
  /// suggestion. Never in a password or a field that opts out of suggestions.
  void _learn(String word) {
    if (_field.suggests && isLearnable(word)) personal?.add(word);
  }

  void _keptChanged() {
    _suggest();
    notifyListeners();
  }

  /// A character key: a letter (uppercase while shifted), a digit or a symbol.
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

  /// Backspace: deletes the last character, or right after an autocorrection,
  /// restores the word as typed and learns it.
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

  /// The punctuation that ended the word at the start of [written].
  static String _stopAfter(String written) => written.substring(written.indexOf(RegExp(r"[^\p{L}'-]", unicode: true)));

  /// Enter: a new line, or the field's own action, after autocorrecting the
  /// word before it.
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

  /// Shift pressed: turns on for one letter, turns off, or locks on with a
  /// quick double press.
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

  /// [emoji] as the picker shows it: in its last chosen skin tone.
  KEmoji shown(KEmoji emoji) => _chosen.shown(emoji);

  /// Types an emoji, or a skin tone of [of], which [of] is then shown in from
  /// now on.
  void typeEmoji(KEmoji emoji, {KEmoji? of}) {
    input.tap();
    _chosen.chose(emoji, of: of);
    _write(emoji.text);
  }

  /// A suggestion chosen: replaces the word being typed and adds a space.
  /// Choosing the word as typed keeps it and learns it.
  void choose(String word) {
    input.tap();
    if (word == _typed) _learn(word);
    _write('$word ', replacing: wordBefore(_before).length);
    _spaced = true;
  }

  /// Whether [word] was learned from the user's typing, so they can ask the
  /// keyboard to forget it.
  bool isOwn(String word) => personal?.words.knows(word) ?? false;

  /// A learned word long-pressed in the suggestions: asks whether to forget it.
  void askToForget(String word) {
    _forgetting = word;
    notifyListeners();
  }

  /// Forgets or keeps the word asked about.
  void answerForget({required bool forget}) {
    if (_forgetting case final word? when forget) personal?.forget(word);
    _forgetting = null;
    notifyListeners();
  }

  void chooseKeyboard() => input.chooseKeyboard();

  double? _height;

  /// Records that the keyboard was drawn [height] tall, and tells the platform
  /// when that changes so it reserves the room.
  void drawnAt(double height) {
    if (height == _height) return;
    _height = height;
    input.heightIs(height);
  }

  @override
  void dispose() {
    personal?.removeListener(_keptChanged);
    settings?.watch(KeyboardPrefs.autocorrect).removeListener(_keptChanged);
    _events.cancel();
    _chosen.dispose();
    super.dispose();
  }
}
