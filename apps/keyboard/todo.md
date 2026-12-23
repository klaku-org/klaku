# Todo

## First version

- **Its calls into Android tried on a phone.** Setting it up and typing
  now go through what Pigeon generates (`pigeons/keyboard.dart`), built
  but not yet run on a phone: turn it on and choose it from the app, type
  in a field, a password field and a terminal, and check the keyboard is
  told of a field shown before its engine was listening.

- **Judge it on the G7 by hand**, in a release build: how soon it shows
  for a field after a cold start (the engine starts with the service), the
  row height (`KeyboardView.rowHeight`, 52), the letters' size and weight,
  and whether the accent on press is seen under a finger, or a key wants a
  preview above it.
- **The text before the cursor** is kept in Dart as it types, and replaced
  by Android's on every cursor move. Typed fast, Android's word may lag a
  key behind; watch for suggestions that flicker, or a double space missed.
  Text sent quickly by `adb shell input text` into a password field loses
  characters (`df#v#23av573` arrived as `df#v#233`); sent a character at
  a time, it arrives whole.
- **Corrections judged by hand**, typing real messages: how common a
  word must be to be corrected to, and how much likelier than the next
  (`Words._commonEnough`, `_clearlyLikelier`, `_resizeCost`), and whether
  the accent on the correction in the strip is seen at a glance.
- **Dark**, and the colours of function and character keys, which are
  close in the light.
- **A key's alternatives held**: é, ñ, and the symbols on the letters,
  shown in a row above the key.
- **Emoji on the phone**: the tones held, and how the grid scrolls, judged
  by hand. The recent ones are kept only while the keyboard runs; keeping
  them on the phone would be keeping something, which the setup page says
  it does not.
- **Emoji searched by name**, which needs a field in the keyboard itself.
- **The web demo**: on a phone's browser, the field there brings up the
  phone's own keyboard too.
- **An icon** of its own.

## Later

- **Delete `moveOldFiles`** (`android/.../OldFiles.kt`) after the release
  that brings it, once the phones that ran the keyboard before it have
  started it once. Not yet tried on a phone with learned words: install
  an older build, learn a word, install this one, and check the word is
  still suggested and `files/config/klaku/keyboard/words.json` holds it.

- The next word suggested.
- Gesture typing.
- More languages; the layouts are data (`domain/layout.dart`).
- A keyboard for the Klaku desktop on a touch screen, from the same
  `KKeys`.
