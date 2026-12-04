# Klaku Notes

Desktop sticky notes (Flutter, one window per note). Open work is in
`todo.md`. The Chrome extension that puts notes on web pages lives on the
`extension` branch.

## Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, `NoteEdge`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules: `NoteFiles` (disk, and the
  folder watch), `SettingsFile`, `Autostart` (the login entry),
  `SingleInstance` (one app per notes folder, over a socket in
  `$XDG_RUNTIME_DIR/klaku`), `Gtk` and `WindowPlatform`. `AppDirs` has the
  paths: everything kept outside the notes is under a `klaku/notes` folder,
  `klaku` being the suite.
- `lib/src/data/repositories`: `NoteStore`, a `NoteBook`, holds the rules
  about notes (settling writes, empty notes not kept, file names);
  `SettingsStore` holds the settings every window draws by.
- `lib/src/ui/<feature>`: a view and its `ChangeNotifier` view model. Window
  lifecycle is `NotesAppViewModel`; views take their view model in.

## Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- `klaku-notes --new` starts a note and `klaku-notes path/to/Note.md` opens
  one; a second launch hands its requests to the app already running over
  the same folder. `linux/org.klaku.Notes.desktop` declares both for a
  launcher and "Open with" (installed by packaging, not yet written).
- Notes are files named for their titles (`Groceries.md`, `Groceries 1.md`),
  renamed when the title settles if they were named for it.
- Notes are in `~/Notes`, or the folder in
  `~/.config/klaku/notes/settings.json` (the settings window sets it, with
  the colour of new notes and text size);
  `KLAKU_NOTES_DIR` overrides both, which keeps test runs off real notes.
- Tests: `flutter test`; `flutter analyze`.

