# Klaku Notes

Desktop sticky notes (Flutter, one window per note). Open work is in
`todo.md`. The Chrome extension that puts notes on web pages lives on the
`extension` branch.

## Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, `NoteEdge`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules: `NoteFiles` (disk, and the
  folder watch), `SettingsFile`, `SingleInstance` (one app per notes folder,
  over a socket in `$XDG_RUNTIME_DIR`), `Gtk` and `WindowPlatform`.
- `lib/src/data/repositories`: `NoteStore`, a `NoteBook`; it holds the rules
  about notes (settling writes, empty notes not kept).
- `lib/src/ui/<feature>`: a view and its `ChangeNotifier` view model. Window
  lifecycle is `NotesAppViewModel`; views take their view model in.

## Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- `klaku_notes --new` starts a note; a second launch hands its request to
  the app already running over the same folder.
- Notes are in `~/Notes`, or the folder in
  `~/.config/klaku-notes/settings.json` (the list's menu sets it);
  `KLAKU_NOTES_DIR` overrides both, which keeps test runs off real notes.
- Tests: `flutter test`; `flutter analyze`.

