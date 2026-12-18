import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';
import '../../domain/layout.dart';

/// Shift: off, on for the next letter, or locked on.
enum ShiftState { off, once, locked }

/// What the keyboard shows, as values: the field typed into, the page of
/// keys and shift, the words suggested, and the emoji.
/// `KeyboardViewModel.state` is it now; a story makes one.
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

  /// Words for the one being typed, likeliest first.
  final List<String> suggestions;

  /// The word being typed, not one known: offered as typed, to keep it so
  /// and learn it.
  final String? typed;

  /// What the word being typed becomes when ended, first of [suggestions]:
  /// what a space or a stop writes.
  final String? correction;

  /// Those of [suggestions] learned from the person typing, which they may
  /// ask the keyboard to forget.
  final Set<String> own;

  /// A word of one's own, held in the suggestions, asked whether to forget.
  final String? forgetting;

  /// Unicode's groups of emoji, those the system draws.
  final List<KEmojiGroup> emoji;

  /// The emoji typed last, the latest first.
  final List<KEmoji> recent;

  /// The skin tone last chosen for each emoji that has them, by its text.
  final Map<String, KEmoji> tones;

  List<List<Keycap>> get rows => rowsOf(page, field);

  /// [emoji] as the picker shows it: in the skin tone last chosen for it.
  KEmoji shown(KEmoji emoji) => tones[emoji.text] ?? emoji;
}
