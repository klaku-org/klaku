import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/field.dart';
import '../../domain/layout.dart';
import 'emoji_picker.dart';
import 'keyboard_view_model.dart';

/// The keyboard as drawn: the words suggested in a strip, over the keys,
/// at the foot of whatever room it is given.
///
/// After Metro's: flat keys set close, letters in lower case light type, a
/// key pressed filling with the accent, and the suggestions a row of plain
/// words.
class KeyboardView extends StatelessWidget {
  const KeyboardView({required this.viewModel, super.key});

  final KeyboardViewModel viewModel;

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
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final rows = viewModel.rows;
        // The same height on every page, the emoji's too: the field above
        // does not jump.
        final height = heightOf(4, inset: inset);
        final emoji = viewModel.page == KeyPage.emoji;
        WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.drawnAt(height));
        return ColoredBox(
          color: colors.background,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: height,
              child: Column(
                children: [
                  if (emoji) ...[
                    SizedBox(height: height - inset - rowHeight - 2 * KLayoutGrid.tight, child: EmojiPicker(viewModel: viewModel)),
                    const SizedBox(height: KLayoutGrid.tight),
                  ] else
                    SizedBox(width: double.infinity, height: stripHeight, child: _Suggestions(viewModel: viewModel)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(KLayoutGrid.tight, 0, KLayoutGrid.tight, KLayoutGrid.tight + inset),
                    child: KKeys(columns: columns, rowHeight: rowHeight, rows: [for (final row in rows) [for (final key in row) _key(context, key)]]),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  KKey _key(BuildContext context, Keycap key) {
    final typography = KlakuTheme.of(context).typography;
    final vm = viewModel;
    return switch (key) {
      Gap() => const KKey.gap(),
      Character(:final text) => () {
        final shown = vm.shift != ShiftState.off && vm.page == KeyPage.letters ? text.toUpperCase() : text;
        return KKey(
          label: shown,
          semanticIdentifier: 'key.$text',
          span: key.span,
          onPressed: () => vm.type(text),
          child: Text(shown, style: typography.title),
        );
      }(),
      Shift() => KKey(
        label: 'Shift',
        semanticIdentifier: 'key.shift',
        span: key.span,
        kind: switch (vm.shift) {
          ShiftState.off => KKeyKind.function,
          ShiftState.once => KKeyKind.tinted,
          ShiftState.locked => KKeyKind.primary,
        },
        toggled: vm.shift != ShiftState.off,
        onPressed: vm.pressShift,
        child: Icon(vm.shift == ShiftState.locked ? KIcons.arrowBigUpDash : KIcons.arrowBigUp),
      ),
      Backspace() => KKey(
        label: 'Backspace',
        semanticIdentifier: 'key.backspace',
        span: key.span,
        kind: KKeyKind.function,
        repeats: true,
        onPressed: vm.backspace,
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
        onPressed: () => vm.turnTo(page),
        child: page == KeyPage.emoji ? const Icon(KIcons.smile) : Text(label, style: typography.label),
      ),
      Space() => KKey(
        label: 'Space',
        semanticIdentifier: 'key.space',
        span: key.span,
        onPressed: vm.space,
        onHeld: vm.chooseKeyboard,
        child: Text('space', style: typography.label),
      ),
      EnterKey() => KKey(
        label: switch (vm.field.enter) {
          Enter.newline => 'New line',
          Enter.enter => 'Enter',
          final action => action.name[0].toUpperCase() + action.name.substring(1),
        },
        semanticIdentifier: 'key.enter',
        span: key.span,
        kind: vm.field.enter == Enter.newline || vm.field.enter == Enter.enter ? KKeyKind.function : KKeyKind.primary,
        onPressed: vm.enter,
        child: Icon(switch (vm.field.enter) {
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

/// The words suggested, in a row from the keys' left edge, as Metro's
/// keyboard set them; pressed, one takes the place of the word typed. One
/// learned from the person typing, held, asks whether to forget it.
class _Suggestions extends StatefulWidget {
  const _Suggestions({required this.viewModel});

  final KeyboardViewModel viewModel;

  @override
  State<_Suggestions> createState() => _SuggestionsState();
}

class _SuggestionsState extends State<_Suggestions> {
  // A word pressed never takes the focus from the field typed into.
  final _focus = <FocusNode>[];

  FocusNode _focusFor(int i) {
    while (_focus.length <= i) {
      _focus.add(FocusNode(canRequestFocus: false, skipTraversal: true));
    }
    return _focus[i];
  }

  @override
  void dispose() {
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final vm = widget.viewModel;
    final words = vm.suggestions;
    if (vm.forgetting case final word?) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
        child: Row(
          children: [
            Expanded(child: Text('Forget “$word”?', style: theme.typography.body.copyWith(color: theme.colors.ink), overflow: TextOverflow.ellipsis)),
            KButton(label: 'keep', variant: KButtonVariant.ghost, focusNode: _focusFor(0), onPressed: () => vm.answerForget(forget: false)),
            const SizedBox(width: KSpace.s8),
            KButton(label: 'forget', variant: KButtonVariant.danger, focusNode: _focusFor(1), onPressed: () => vm.answerForget(forget: true)),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
      child: Row(
        children: [
          for (final (i, word) in words.indexed)
            KSurface(
              onPressed: () => vm.choose(word),
              onLongPress: vm.isOwn(word) ? () => vm.askToForget(word) : null,
              focusNode: _focusFor(i),
              semanticLabel: word,
              semanticIdentifier: 'suggestion.$i',
              height: KeyboardView.stripHeight,
              padding: const EdgeInsets.symmetric(horizontal: KSpace.s12),
              alignment: Alignment.center,
              child: Text(word, style: theme.typography.title.copyWith(color: i == 0 ? theme.colors.ink : theme.colors.inkMuted)),
            ),
        ],
      ),
    );
  }
}
