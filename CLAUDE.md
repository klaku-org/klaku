# Klaku Notes

Desktop sticky notes (Flutter, one window per note). Open work is in
`todo.md`. The Chrome extension that puts notes on web pages lives on the
`extension` branch.

## Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, `NoteEdge`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules: `NoteFiles` (disk), `Gtk` and
  `WindowPlatform`.
- `lib/src/data/repositories`: `NoteStore`, a `NoteBook`; it holds the rules
  about notes (settling writes, empty notes not kept).
- `lib/src/ui/<feature>`: a view and its `ChangeNotifier` view model. Window
  lifecycle is `NotesAppViewModel`; views take their view model in.

## Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- Tests: `flutter test`; `flutter analyze`.

