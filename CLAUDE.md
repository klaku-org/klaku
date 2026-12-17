# Klaku

A suite of small Flutter apps in one Dart workspace: the root
`pubspec.yaml` lists the apps and packages, which share one lockfile and one
Flutter (the flake's). Apps live in `apps/`, what they share in `packages/`.
`LICENSE` (GPL-3.0) covers the repository. Before each commit,
`.githooks/pre-commit` analyzes and tests what it touches (the flake's
shell sets `core.hooksPath`); `--no-verify` skips it.

Every app's screens are split the same way. A `<screen>_view.dart` draws
from values alone: a state (`<screen>_state.dart`, where it has many) and
`on…` callbacks, a null one leaving its command out. A `<screen>_page.dart`
is thin: it listens to the view model and hands the view its state and
callbacks. Each app's `lib/views.dart` exports its views for the
Widgetbook, and its `test/layering_test.dart` fails one that reaches a view
model, a page, `data/` or the platform; the Widgetbook's `apps_test.dart`
fails a view with no story. The steps for a new screen are in
`.claude/rules/app-screens.md`. What differs by platform is the
app's `Environment` (`lib/src/data/services/environment.dart`), made once
per platform: Android's and the desktop's in `native_environment.dart`,
the web demo's in `main_web.dart` or the class itself. The calculator has
no services, so it has no Environment; Notes on a phone, a different app
(pages, shared storage), still makes what it runs over in `main.dart`.

- `apps/notes`: **Klaku Notes**, sticky notes: on the desktop one window per
  note, on Android a list with a note open over it.
  Open work is in `apps/notes/todo.md`. The Chrome extension that puts notes
  on web pages lives on the `extension` branch, from before the workspace.
- `apps/calculator`: **Klaku Calculator**, a sum typed or tapped, its answer
  shown as it is written, worked out exactly (fractions of `BigInt`s, so
  0.1 + 0.2 is 0.3), and kept on a tape. `lib/src/domain` has the numbers
  (`Exact`, `formatNumber`) and the sums (`evaluate`, `tidy`);
  `lib/src/ui/calculator` the page and its view model. No platform code of
  its own (`test/layering_test.dart` holds that): its window is
  `klaku_window`'s `AppWindow`, frameless on Linux.
  Run with `klaku-calculator-run`; open work in `apps/calculator/todo.md`.
- `apps/files`: **Klaku Files**, a file manager of tiles that is also a
  phone's home: the desktop is a folder (`Documents/Desktop` on Android,
  `~/Desktop` on Linux), its files the tiles, apps among them as files that
  open them. On Linux it is a frameless window over the home
  (`FilesWindowPage`, `FolderViewModel`); on Android two activities:
  `HomeActivity` (`homeMain`), the phone's home (`HomePage`,
  `HomeViewModel`): the desktop, every app a swipe across (`AndroidApps`,
  Android's `LauncherApps`), an app pinned being a `.desktop` file whose
  `X-Klaku-Android=` names it; and `MainActivity`, the file manager, an app
  on it like any other, a page for each folder over shared storage
  (`FolderPage`), once all-files access is given
  (`AndroidStorage`, `MainActivity`; `OpenProvider` hands a file to the
  app that opens it); the web demo is the window over a home kept in memory
  (`main_web.dart`). Its views are drawn from
  values in the Widgetbook: `FolderView` (a folder on a phone, its trail
  small over its name, tiles or a list, things chosen), `HomeView` (the desktop folder as home: the
  time, the tiles low, search and every app at the foot), `AddHereView`
  (what an empty cell held adds) and `FilesWindowView` (a window on the
  desktop: places down the side, a table to sort). `lib/src/domain` has
  `Entry`, what is in a folder, and `Place` and `Crumb`;
  `lib/src/data/services` the platform: `FolderFiles` (a folder on any
  `package:file` file system, read as `Entry`s, changed, watched), the
  `Trash` (the freedesktop.org spec), `XdgPlaces`, `AppIcons` and the
  `Opener` (`xdg-open`, or a `.desktop` file's `Exec=`); `FolderStore` is
  the folder open, read again as it changes. Run with `klaku-files-run`;
  open work in `apps/files/todo.md`. The design is the canvas "Klaku Files
  as home".
- `apps/keyboard`: **Klaku Keyboard**, an Android keyboard after Metro's:
  `klaku_ui`'s `KKeys`, words suggested from `assets/words/en.txt` (AOSP's
  English list, Apache 2.0, made by `tool/words.dart`) and from the
  words it learns (`PersonalWords`: typed twice, kept in `words.json` in
  the app's files, out of backups, listed in the app), no autocorrect;
  emoji from Unicode's list (`tool/emoji.dart`), only those the phone's
  Android draws, in a picker with their skin tones held.
  `KeyboardService` (Kotlin) is the input method: it starts a Flutter
  engine of its own at `keyboardMain` in `lib/main.dart`, keeps it, and
  draws it in the keyboard's window; `AndroidTextInput` is its channel,
  `ControllerTextInput` a field in the page, for the desktop and tests.
  `main` is the app as opened: on the phone, turning it on and choosing it
  (`MainActivity`); elsewhere, a field with the keyboard under it. No
  network permission in a release build. On a phone: `flutter run` from
  `apps/keyboard`, then turn it on from the app; on the desktop,
  `klaku-keyboard-run`. Open work in `apps/keyboard/todo.md`.
- `apps/launcher`: **Klaku Launcher**, an Android home screen after Metro:
  start, the time large and the pinned apps as tiles low on the screen within
  reach, with a search at its foot; and a swipe across, apps, every app by
  name with a search. `lib/src/data/services` is the platform: where apps
  come from (`AndroidAppSource`, over channels to `MainActivity`: Android's
  `LauncherApps`, icons drawn to PNGs, the one-colour layer where there is
  one, and word when apps change; `SampleAppSource` elsewhere), the Home
  button, and `StartFile`, start as JSON (`start.json` in the app's
  files on Android, `~/.config/klaku/launcher` on the desktop).
  `lib/src/data/repositories` holds the rules: `AppCatalog` keeps the apps
  and reads them again only when they change, `StartStore` the tiles and
  where they are (for each count of columns arranged on, holes and all,
  drawn by `klaku_ui`'s `KTileBoard`), kept
  at each change. `test/layering_test.dart` keeps the platform below them. On a phone: `flutter run`
  from `apps/launcher`, then choose it as the home app. On the desktop,
  `klaku-launcher-run` shows the sample apps; `lib/main_web.dart` is the
  web demo on klaku.org, the same over a start kept in memory. Open work in
  `apps/launcher/todo.md`.
- `packages/klaku_ui`: the **design system** every app draws with, on
  Flutter's widgets layer; nothing imports Material or Cupertino, and tests
  hold that. Its README is the guide; `widgetbook/` is its Widgetbook, every
  component in every state (klaku.org/design), and under Apps a folder per
  app of its screens (`widgetbook/lib/apps/`); `plan.md` is
  the rebuild under way, phase by phase. Colour and type are worked out in
  `lib/src/tokens` (plain Dart) and written out for klaku.org and design
  tools by `dart run tool/tokens.dart`. After a change in look, `flutter
  test --update-goldens` there and in the apps (`test/screens/`, each app's
  screens light and dark), and look at the diff.
- `packages/klaku_window`: the frame a **frameless window** draws for itself,
  for every app: `WindowTitle` (a header the window moves by, its close
  last), `WindowBar`, `ResizeFrame` and `WindowEdge`, and `AppWindow`, the
  one window of an app that has one (frameless on Linux, where its runner
  opens it undecorated), in `klaku_window.dart`, which runs anywhere; and
  `gtk.dart`, the GTK calls behind them over `dart:ffi`, for the desktop
  alone.
- `packages/klaku_app`: **`KlakuApp`**, every app's root: the design
  system's `KApp`, open to agents by its `id`, in the system's accent and
  contrast (the XDG portal over D-Bus on Linux, the palette on Android, by
  its plugin), followed as they change.
- `packages/klaku_agent`: every app **open to agents**. `KlakuApp`'s
  required `id` (`calculator`) calls `KlakuAgent.listen`, which serves the
  app's semantics tree, what a screen reader reads, over a socket in
  `$XDG_RUNTIME_DIR/klaku/agent`, when `KLAKU_AGENT=1` is set (never under
  `flutter test`); `SemanticsTree` reads it and does actions on it by a
  node's `semanticIdentifier`, id or label. `klaku apps | tree <app> | act
  <app> <node> <action> [text]` (`bin/klaku.dart`, plain Dart, in the
  flake's shell) is the agent's side, and `klaku mcp` the same as an MCP
  server, which `.mcp.json` declares. Each app's `test/agent_test.dart`
  runs `expectAgentReady` (`testing.dart`: nothing to press unlabelled, no
  field that cannot be focused, no name twice) over each of its screens,
  and `klaku_agent`'s `apps_test.dart` fails an app without one. Open work
  in `packages/klaku_agent/todo.md`.
- `site`: **klaku.org**, built with 11ty (Node comes with the flake). Pages
  are markdown in `site/src`, the layout `src/_includes/base.njk`. From
  `site`: `npm install` once, `npm start` to serve with reload, `npm run
  build` into `_site/`; `npm run demo` first builds the apps' web demos into
  `src/<app>/demo/` (not kept in git). Netlify builds both, from
  `netlify.toml` at the root, with Flutter from `plugins/flutter`: the
  flake's release, pinned there too, so a Flutter update changes both.

## Klaku Notes

Paths below are in `apps/notes`.

### Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules. Files go through
  `package:file`'s `FileSystem`: `NoteFiles` (the notes folder, layout, and
  its watch) and `SettingsFile` are written once against it, on
  `LocalFiles.fs` on the desktop and the phone and a `MemoryFileSystem` in
  the web demo and tests. Other platform services are interfaces:
  `WindowPlatform` (`nativeWindowPlatform`, over `klaku_window`'s `Gtk`; the
  desk on the web) and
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
- Notes are files named for their `# ` titles; how, in
  `lib/src/domain/note_names.dart`.
- Notes are in `~/Notes`, or the folder in
  `~/.config/klaku/notes/settings.json` (the settings window sets it, with
  the colour of new notes and text size);
  `KLAKU_NOTES_DIR` overrides both, which keeps test runs off real notes.
- Tests: `flutter test`; `flutter analyze`, from `apps/notes`. `flutter pub
  get` anywhere in the repository resolves the whole workspace.

