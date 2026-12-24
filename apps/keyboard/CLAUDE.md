# Klaku Keyboard

**Klaku Keyboard**, an Android keyboard:
`klaku_ui`'s `KKeys`, words suggested from `assets/words/en.txt` (AOSP's
English list, Apache 2.0, made by `tool/words.dart`) and from the
words it learns (`PersonalWords`: kept as typed from the strip, or put
back by backspace after a correction; in `words.json` in the app's files,
out of backups, listed in the app); a typo corrected as it is ended
(`Words.correction`, a slip a finger makes to a common word), shown first
in the strip, and turned off in the app (`settings.json`);
emoji from `klaku_ui`'s `KEmojiPicker` (Unicode's list, made by its
`tool/emoji.dart`), only those the phone's Android draws, their skin
tones held.
`KeyboardService` (Kotlin) is the input method: it starts a Flutter
engine of its own at `keyboardMain` in `lib/main.dart` (its root in
`lib/keyboard.dart`'s spec), keeps it, and
draws it in the keyboard's window; `AndroidTextInput` is its side in
Dart, through the calls Pigeon generates from `pigeons/keyboard.dart`
(which the setup's `AndroidKeyboardSetup` and `MainActivity` use too;
`dart run pigeon --input pigeons/keyboard.dart` after changing it),
`ControllerTextInput` a field in the page, for the desktop and tests.
Its words (not its keys' letters) are `lib/l10n`'s ARB files, English
and German, generated into `lib/src/l10n/generated` by `flutter gen-l10n`
(`l10n.yaml`) and read through `stringsOf`.
`main` is the app as opened: on the phone, turning it on and choosing it
(`MainActivity`); elsewhere, a field with the keyboard under it. No
network permission in a release build. On a phone: `flutter run` from
`apps/keyboard`, then turn it on from the app; on the desktop,
`klaku dev run keyboard`. Open work in `apps/keyboard/todo.md`.
