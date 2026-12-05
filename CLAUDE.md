# Klaku

A suite of small Flutter desktop apps in one Dart workspace: the root
`pubspec.yaml` lists the apps, which share one lockfile and one Flutter (the
flake's). Apps live in `apps/`; code two apps come to share goes in
`packages/` when there is a second app to share it. `LICENSE` (GPL-3.0)
covers the repository.

- `apps/notes`: **Klaku Notes**, sticky notes: on the desktop one window per
  note, on Android a list with a note open over it.
  Open work is in `apps/notes/todo.md`. The Chrome extension that puts notes
  on web pages lives on the `extension` branch, from before the workspace.
- `site`: **klaku.org**, built with 11ty (Node comes with the flake). Pages
  are markdown in `site/src`, the layout `src/_includes/base.njk`. From
  `site`: `npm install` once, `npm start` to serve with reload, `npm run
  build` into `_site/`; `npm run demo` first builds the Notes web demo into
  `src/notes/demo/` (not kept in git). Netlify builds both, from
  `netlify.toml` at the root, with Flutter from `plugins/flutter`: the
  flake's release, pinned there too, so a Flutter update changes both.

## Klaku Notes

Paths below are in `apps/notes`.

### Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, `NoteEdge`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules. Files go through
  `package:file`'s `FileSystem`: `NoteFiles` (the notes folder, layout, and
  its watch) and `SettingsFile` are written once against it, on
  `LocalFiles.fs` on the desktop and the phone and a `MemoryFileSystem` in
  the web demo and tests. Other platform services are interfaces:
  `WindowPlatform` (`nativeWindowPlatform`, `Gtk`; the desk on the web) and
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

### Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- Web demo: `flutter run -d chrome -t lib/main_web.dart` from `apps/notes`,
  or `flutter build web -t lib/main_web.dart` into `build/web`: the desktop
  app on a desk in the page, over sample notes kept in memory.
- Android: `flutter run` from `apps/notes` with a phone on USB (debugging
  on). The flake brings the SDK, NDK and JDK. Notes are files in
  `Documents/Notes` in shared storage, which takes all-files access (the
  storage permission before Android 11), asked for on first start.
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
- Tests: `flutter test`; `flutter analyze`, from `apps/notes`. `flutter pub
  get` anywhere in the repository resolves the whole workspace.

