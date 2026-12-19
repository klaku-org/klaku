import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';
import '../../domain/layout.dart';
import 'keyboard_state.dart';

/// The keyboard as drawn from [state] alone: the words suggested in a
/// strip, over the keys, at the foot of whatever room it is given.
///
/// Flat keys set close, letters in lower case light type, a key pressed
/// filling with the accent, and the suggestions a row of plain words: the
/// design system's keys, with nothing between the finger and the letter.
class KeyboardView extends StatelessWidget {
  const KeyboardView({
    required this.state,
    required this.onType,
    required this.onSpace,
    required this.onBackspace,
    required this.onEnter,
    required this.onShift,
    required this.onTurnTo,
    required this.onEmoji,
    required this.onChoose,
    required this.onAskToForget,
    required this.onAnswerForget,
    required this.onChooseKeyboard,
    this.onDrawn,
    super.key,
  });

  final KeyboardState state;

  /// A character key, as the key has it: shift is the view model's to apply.
  final ValueChanged<String> onType;
  final VoidCallback onSpace;
  final VoidCallback onBackspace;
  final VoidCallback onEnter;
  final VoidCallback onShift;
  final ValueChanged<KeyPage> onTurnTo;

  /// An emoji pressed, or one of [of]'s tones chosen.
  final void Function(KEmoji emoji, KEmoji? of) onEmoji;

  /// A suggestion chosen.
  final ValueChanged<String> onChoose;

  /// A word of one's own held in the suggestions.
  final ValueChanged<String> onAskToForget;

  /// The word asked about forgotten, or kept.
  final ValueChanged<bool> onAnswerForget;

  /// The space bar held: the system's list of keyboards.
  final VoidCallback onChooseKeyboard;

  /// The keyboard was drawn this tall, which the platform makes room for.
  final ValueChanged<double>? onDrawn;

  /// A row of keys: the least a finger needs, and some over.
  static const rowHeight = KSpace.s48 + KSpace.s4;

  /// The strip of suggestions.
  static const stripHeight = KSpace.s48;

  /// How tall the keyboard is with [rows] of keys, over [inset], the
  /// system's bars below it.
  static double heightOf(int rows, {double inset = 0}) =>
      stripHeight + rows * rowHeight + (rows - 1) * KLayoutGrid.tight + KLayoutGrid.tight + inset;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final rows = state.rows;
    // The same height on every page, the emoji's too: the field above
    // does not jump.
    final height = heightOf(4, inset: inset);
    final emoji = state.page == KeyPage.emoji;
    if (onDrawn case final drawn?) WidgetsBinding.instance.addPostFrameCallback((_) => drawn(height));
    return ColoredBox(
      color: colors.background,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              if (emoji) ...[
                SizedBox(
                  height: height - inset - rowHeight - 2 * KLayoutGrid.tight,
                  child: KEmojiPicker(groups: state.emoji, recent: state.recent, shown: state.shown, onEmoji: onEmoji),
                ),
                const SizedBox(height: KLayoutGrid.tight),
              ] else
                SizedBox(
                  width: double.infinity,
                  height: stripHeight,
                  child: _Suggestions(view: this),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(KLayoutGrid.tight, 0, KLayoutGrid.tight, KLayoutGrid.tight + inset),
                child: KKeys(
                  columns: columns,
                  rowHeight: rowHeight,
                  rows: [
                    for (final row in rows) [for (final key in row) _key(context, key)],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  KKey _key(BuildContext context, Keycap key) {
    final typography = KlakuTheme.of(context).typography;
    return switch (key) {
      Gap() => const KKey.gap(),
      Character(:final text) => () {
        final shown = state.shift != ShiftState.off && state.page == KeyPage.letters ? text.toUpperCase() : text;
        return KKey(
          label: shown,
          semanticIdentifier: 'key.$text',
          span: key.span,
          onPressed: () => onType(text),
          child: Text(shown, style: typography.title),
        );
      }(),
      Shift() => KKey(
        label: 'Shift',
        semanticIdentifier: 'key.shift',
        span: key.span,
        kind: switch (state.shift) {
          ShiftState.off => KKeyKind.function,
          ShiftState.once => KKeyKind.tinted,
          ShiftState.locked => KKeyKind.primary,
        },
        toggled: state.shift != ShiftState.off,
        onPressed: onShift,
        child: Icon(state.shift == ShiftState.locked ? KIcons.arrowBigUpDash : KIcons.arrowBigUp),
      ),
      Backspace() => KKey(
        label: 'Backspace',
        semanticIdentifier: 'key.backspace',
        span: key.span,
        kind: KKeyKind.function,
        repeats: true,
        onPressed: onBackspace,
        child: const Icon(KIcons.delete),
      ),
      ToPage(:final page, :final label) => KKey(
        label: switch (page) {
          KeyPage.letters => 'Letters',
          KeyPage.symbols => 'Digits and symbols',
          KeyPage.more => 'More symbols',
          KeyPage.emoji => 'Emoji',
        },
        semanticIdentifier: 'key.${page.name}',
        span: key.span,
        kind: KKeyKind.function,
        onPressed: () => onTurnTo(page),
        child: page == KeyPage.emoji ? const Icon(KIcons.smile) : Text(label, style: typography.label),
      ),
      Space() => KKey(
        label: 'Space',
        semanticIdentifier: 'key.space',
        span: key.span,
        onPressed: onSpace,
        onHeld: onChooseKeyboard,
        child: Text('space', style: typography.label),
      ),
      EnterKey() => KKey(
        label: switch (state.field.enter) {
          Enter.newline => 'New line',
          Enter.enter => 'Enter',
          final action => action.name[0].toUpperCase() + action.name.substring(1),
        },
        semanticIdentifier: 'key.enter',
        span: key.span,
        kind: state.field.enter == Enter.newline || state.field.enter == Enter.enter
            ? KKeyKind.function
            : KKeyKind.primary,
        onPressed: onEnter,
        child: Icon(switch (state.field.enter) {
          Enter.newline || Enter.enter => KIcons.cornerDownLeft,
          Enter.search => KIcons.search,
          Enter.send => KIcons.send,
          Enter.go || Enter.next => KIcons.arrowRight,
          Enter.previous => KIcons.arrowLeft,
          Enter.done => KIcons.check,
        }),
      ),
    };
  }
}

/// The words suggested, in a row from the keys' left edge; pressed, one
/// takes the place of the word typed. A word not known comes first as
/// typed, in quotes, to keep it so and learn it; a correction, what a
/// space will write, in the accent, so a word is never changed unseen. One
/// learned from the person typing, held, asks whether to forget it.
/// Nothing in it takes the focus from the field typed into.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.view});

  final KeyboardView view;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final state = view.state;
    final words = state.suggestions;
    if (state.forgetting case final word?) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
        child: KConfirmInline(
          question: 'Forget “$word”?',
          confirmLabel: 'forget',
          danger: true,
          takesFocus: false,
          onAnswer: view.onAnswerForget,
        ),
      );
    }
    Widget word(String word, {required String label, required String id, required Color color, String? shown}) =>
        KSurface(
          onPressed: () => view.onChoose(word),
          onLongPress: state.own.contains(word) ? () => view.onAskToForget(word) : null,
          takesFocus: false,
          semanticLabel: label,
          semanticIdentifier: id,
          height: KeyboardView.stripHeight,
          padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
          alignment: Alignment.center,
          child: Text(shown ?? word, style: theme.typography.title.copyWith(color: color)),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
      child: Row(
        children: [
          if (state.typed case final typed?)
            word(typed, label: 'keep “$typed”', id: 'suggestion.typed', color: colors.inkMuted, shown: '“$typed”'),
          for (final (i, suggestion) in words.indexed)
            word(
              suggestion,
              label: suggestion,
              id: 'suggestion.$i',
              color: suggestion == state.correction
                  ? colors.accentInk
                  : i == 0 && state.typed == null
                  ? colors.ink
                  : colors.inkMuted,
            ),
        ],
      ),
    );
  }
}
