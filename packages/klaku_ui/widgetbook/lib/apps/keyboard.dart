import 'package:flutter/widgets.dart';
import 'package:klaku_keyboard/views.dart';
import 'package:klaku_ui/klaku_ui.dart' show KEmoji, KEmojiGroup;
import 'package:widgetbook/widgetbook.dart' hide Field;

import 'frame.dart';

/// Klaku Keyboard: the keyboard on each of its pages, and the app: setting
/// it up, its settings and the words it has learned.
final keyboard = WidgetbookFolder(
  name: 'Keyboard',
  children: [
    WidgetbookComponent(
      name: 'KeyboardView',
      useCases: [
        WidgetbookUseCase(name: 'each page', builder: (context) => _keyboard(_paged(context))),
        WidgetbookUseCase(
          name: 'words suggested',
          builder: (context) =>
              _keyboard(const KeyboardState(suggestions: ['Lisbon', 'list', 'listen', 'lit'], own: {'Lisbon'})),
        ),
        WidgetbookUseCase(
          name: 'a word corrected',
          builder: (context) =>
              _keyboard(const KeyboardState(suggestions: ['the', 'they'], typed: 'teh', correction: 'the')),
        ),
        WidgetbookUseCase(
          name: 'asked whether to forget a word',
          builder: (context) =>
              _keyboard(const KeyboardState(suggestions: ['Lisbon', 'list'], own: {'Lisbon'}, forgetting: 'Lisbon')),
        ),
        WidgetbookUseCase(
          name: 'emoji',
          builder: (context) => _keyboard(
            KeyboardState(page: KeyPage.emoji, emoji: _emoji, recent: [_waving.tones[2], _emoji.first.emoji[3]]),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'SetupView',
      useCases: [
        WidgetbookUseCase(
          name: 'each step',
          builder: (context) {
            final step = context.knobs.object.dropdown<SetupStep>(
              label: 'where it stands',
              options: const [SetupStep.off, SetupStep.on],
              initialOption: SetupStep.off,
              labelBuilder: (s) => s.name,
            );
            return framed(phone, SetupView(step: step, onTurnOn: ignore, onChoose: ignore));
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'SettingsView',
      useCases: [
        WidgetbookUseCase(
          name: 'set up',
          builder: (context) {
            final autocorrect = context.knobs.boolean(label: 'correct typos', initialValue: true);
            return framed(
              phone,
              SettingsView(
                words: 3,
                autocorrect: autocorrect,
                onWords: ignore,
                onAutocorrect: ignore,
                onChoose: ignore,
              ),
            );
          },
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'WordsView',
      useCases: [
        WidgetbookUseCase(
          name: 'words learned',
          builder: (context) => framed(
            phone,
            WordsView(
              words: const ['Atlanta', 'Klaku', 'Lisbon'],
              onAdd: (_) => true,
              onForget: ignore,
              onBack: ignore,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'none yet',
          builder: (context) =>
              framed(phone, WordsView(words: const [], onAdd: (_) => true, onForget: ignore, onBack: ignore)),
        ),
      ],
    ),
  ],
);

/// The keyboard as the knobs set it: its page, shift, and the field's enter.
KeyboardState _paged(BuildContext context) {
  final page = context.knobs.object.dropdown<KeyPage>(
    label: 'page',
    options: const [KeyPage.letters, KeyPage.symbols, KeyPage.more],
    initialOption: KeyPage.letters,
    labelBuilder: (p) => p.name,
  );
  final shift = context.knobs.object.dropdown<ShiftState>(
    label: 'shift',
    options: ShiftState.values,
    initialOption: ShiftState.off,
    labelBuilder: (s) => s.name,
  );
  final enter = context.knobs.object.dropdown<Enter>(
    label: 'enter',
    options: Enter.values,
    initialOption: Enter.newline,
    labelBuilder: (e) => e.name,
  );
  return KeyboardState(
    page: page,
    shift: shift,
    field: Field(caps: Caps.sentences, enter: enter),
  );
}

Widget _keyboard(KeyboardState state) => framed(
  Size(phone.width, KeyboardView.heightOf(4)),
  KeyboardView(
    state: state,
    onType: ignore,
    onSpace: ignore,
    onBackspace: ignore,
    onEnter: ignore,
    onShift: ignore,
    onTurnTo: ignore,
    onEmoji: ignore,
    onChoose: ignore,
    onAskToForget: ignore,
    onAnswerForget: ignore,
    onChooseKeyboard: ignore,
  ),
);

const _tones = ['🏻', '🏼', '🏽', '🏾', '🏿'];
const _toneNames = ['light', 'medium-light', 'medium', 'medium-dark', 'dark'];

KEmoji _toned(String text, String name) => KEmoji(
  text,
  name,
  tones: [for (final (i, tone) in _tones.indexed) KEmoji('$text$tone', '$name, ${_toneNames[i]} skin tone')],
);

final _waving = _toned('👋', 'waving hand');

final _emoji = [
  const KEmojiGroup('Smileys & Emotion', [
    KEmoji('😀', 'grinning face'),
    KEmoji('😂', 'face with tears of joy'),
    KEmoji('🙂', 'slightly smiling face'),
    KEmoji('😍', 'smiling face with heart-eyes'),
    KEmoji('🤔', 'thinking face'),
    KEmoji('😴', 'sleeping face'),
    KEmoji('😭', 'loudly crying face'),
    KEmoji('😡', 'enraged face'),
  ]),
  KEmojiGroup('People & Body', [
    _waving,
    _toned('👍', 'thumbs up'),
    _toned('👏', 'clapping hands'),
    _toned('🙏', 'folded hands'),
  ]),
  const KEmojiGroup('Animals & Nature', [
    KEmoji('🐶', 'dog face'),
    KEmoji('🐱', 'cat face'),
    KEmoji('🌻', 'sunflower'),
    KEmoji('🌳', 'deciduous tree'),
  ]),
  const KEmojiGroup('Food & Drink', [KEmoji('🍋', 'lemon'), KEmoji('🍞', 'bread'), KEmoji('☕', 'hot beverage')]),
];
