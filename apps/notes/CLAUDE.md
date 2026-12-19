# Klaku Notes

**Klaku Notes**, sticky notes: on the desktop one window per note, on
Android a note to take down, new each time it starts (`ui/mobile`); notes
are found and opened in Klaku Files. Open work is in `todo.md`. The
Chrome extension that puts notes on web pages lives on the `extension`
branch, from before the workspace. Paths below are in `apps/notes`.

## Layout

- `lib/notes.dart`: what an app showing notes among other files needs,
  for Klaku Files: what a note's tile shows (`markdownSummary`), and a
  folder's notes opened and edited in place (`NoteFolder`, `OpenNote`,
  in `ui/hosted`), in a `FixedNoteHost`, as on a phone's page.
- `lib/src/domain`: the immutable `Note`, `NoteColor`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules. Files go through
  `package:file`'s `FileSystem`: `NoteFiles` (the notes folder, each
  note's colour in the folder's `.layout.json` shared with Files, the
  windows' layout, and its watch) and `SettingsFile` are written once
  against it, on
  `LocalFiles.fs` on the desktop and the phone and a `MemoryFileSystem` in
  the web demo and tests. Other platform services are interfaces:
  `WindowPlatform`, from `klaku_window` (`nativeWindowPlatform`, over its
  `Gtk`; the desk on the web), and
  `Autostart` (`DesktopEntryAutostart`, the login entry). Only these and
  `main.dart` may import `dart:io`, `dart:ffi`, `package:file/local.dart` or
  Flutter's internal windowing API; `test/layering_test.dart` holds the line,
  since the web build would compile it and fail only at run time.
  `SingleInstance` is one app per notes folder, over a socket in
  `$XDG_RUNTIME_DIR/klaku`. `AppDirs` has the paths: everything kept outside
  the notes is under a `klaku/notes` folder, `klaku` being the suite.
- `lib/src/desk`: a window manager drawn in the page, `DeskPlatform`, the
  `WindowPlatform` of the web demo. Nothing in it knows about notes.
- `lib/src/data/repositories`: `NoteStore`, a `NoteBook`, holds the rules
  about notes (settling writes, empty notes not kept, file names);
  `SettingsStore` holds the settings every window draws by.
- `lib/src/ui/<feature>`: a view and its `ChangeNotifier` view model. Window
  lifecycle is `NotesAppViewModel`; on Android, `ui/mobile` has the pages
  (`MobileAppViewModel`) and `AndroidStorage` the folders, over a channel to
  `MainActivity`. Views take their view model in.
  Views draw with `klaku_ui` alone; `ui/core/notes_theme.dart` has the app
  root (`notesApp`) and which swatch each `NoteColor` is.

## Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- Web demo: `flutter run -d chrome -t lib/main_web.dart` from `apps/notes`,
  or `flutter build web -t lib/main_web.dart` into `build/web`: the desktop
  app on a desk in the page, over sample notes kept in memory.
- Android: `flutter run` from `apps/notes` with a phone on USB (debugging
  on). The flake brings the SDK, NDK and JDK, and `scrcpy`, the phone in
  a window. Notes are files in `Documents/Notes` in shared storage, which
  takes all-files access (the storage permission before Android 11), asked
  for on first start.
- `klaku-notes --new` starts a note and `klaku-notes path/to/Note.md` opens
  one; a second launch hands its requests to the app already running over
  the same folder. `linux/org.klaku.Notes.desktop` declares both for a
  launcher and "Open with" (installed by packaging, not yet written).
- Notes are files named for their `# ` titles; how, in
  `lib/src/domain/note_names.dart`.
- Notes are in `~/Notes`, or the folder in
  `~/.config/klaku/notes/settings.json` (the settings window sets it, with
  the colour of new notes and text size);
  `KLAKU_NOTES_DIR` overrides both, which keeps test runs off real notes.
- Tests: `flutter test`; `flutter analyze`, from `apps/notes`. `flutter pub
  get` anywhere in the repository resolves the whole workspace.
