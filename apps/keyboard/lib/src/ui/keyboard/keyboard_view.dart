import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';
import '../../domain/layout.dart';
import 'keyboard_state.dart';

/// The keyboard, drawn from [state] alone: a strip of suggestions above the
/// keys, at the bottom of the space it's given.
///
/// Flat keys set close together, lowercase letters in a light weight, pressed
/// keys filled with the accent, and suggestions as a row of plain words: the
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

  /// A character key pressed, with the character as labelled; the view model
  /// applies shift.
  final ValueChanged<String> onType;
  final VoidCallback onSpace;
  final VoidCallback onBackspace;
  final VoidCallback onEnter;
  final VoidCallback onShift;
  final ValueChanged<KeyPage> onTurnTo;

  /// An emoji pressed, or a skin tone of [of] chosen.
  final void Function(KEmoji emoji, KEmoji? of) onEmoji;

  /// A suggestion chosen.
  final ValueChanged<String> onChoose;

  /// A learned word long-pressed in the suggestions.
  final ValueChanged<String> onAskToForget;

  /// The answer to whether to forget the word asked about.
  final ValueChanged<bool> onAnswerForget;

  /// The space bar long-pressed: opens the system's keyboard picker.
  final VoidCallback onChooseKeyboard;

  /// Reports the height the keyboard was drawn at, so the platform reserves
  /// room for it.
  final ValueChanged<double>? onDrawn;

  /// Height of a key row: a comfortable touch target plus a little extra.
  static const rowHeight = KSpace.s48 + KSpace.s4;

  static const stripHeight = KSpace.s48;

  /// The keyboard's height with [rows] rows of keys, plus [inset] for the
  /// system bars below it.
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

/// The suggestions, in a row aligned with the keys' left edge. Pressing one
/// replaces the word being typed. An unknown word is offered first, as typed
/// and in quotes, so the user can keep it and have it learned. The correction,
/// which a space will write, is shown in the accent, so a word is never changed
/// without the user seeing it. Long-pressing a learned word asks whether to
/// forget it. Nothing here takes focus from the target field.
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
