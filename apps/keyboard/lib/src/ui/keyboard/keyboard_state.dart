import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';
import '../../domain/layout.dart';

/// Shift: off, on for the next letter, or locked on.
enum ShiftState { off, once, locked }

/// Everything the keyboard shows, as plain values: the target field, the
/// current page and shift state, the suggestions, and the emoji.
/// `KeyboardViewModel.state` builds the current one; Widgetbook stories build
/// their own.
@immutable
class KeyboardState {
  const KeyboardState({
    this.field = Field.prose,
    this.page = KeyPage.letters,
    this.shift = ShiftState.off,
    this.suggestions = const [],
    this.typed,
    this.correction,
    this.own = const {},
    this.forgetting,
    this.emoji = const [],
    this.recent = const [],
    this.tones = const {},
  });

  final Field field;
  final KeyPage page;
  final ShiftState shift;

  /// Suggestions for the word being typed, most likely first.
  final List<String> suggestions;

  /// The word being typed, if it isn't a known word: offered as typed so the
  /// user can keep it and have it learned.
  final String? typed;

  /// What the word being typed becomes when it's finished (the first of
  /// [suggestions]): what a space or punctuation will write.
  final String? correction;

  /// The [suggestions] learned from the user's typing, which they can ask the
  /// keyboard to forget.
  final Set<String> own;

  /// A learned word long-pressed in the suggestions, pending confirmation to
  /// forget it.
  final String? forgetting;

  /// Unicode's emoji groups, limited to emoji the system can draw.
  final List<KEmojiGroup> emoji;

  /// Recently typed emoji, most recent first.
  final List<KEmoji> recent;

  /// The last skin tone chosen for each emoji that has tones, keyed by the base
  /// emoji's text.
  final Map<String, KEmoji> tones;

  List<List<Keycap>> get rows => rowsOf(page, field);

  /// [emoji] as the picker shows it: in its last chosen skin tone.
  KEmoji shown(KEmoji emoji) => tones[emoji.text] ?? emoji;
}
