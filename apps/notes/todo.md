# Todo

Notes is becoming a projection over Klaku Files: a note is opened and
edited from Files, and on Android Notes no longer has a list. The steps
are in `apps/files/todo.md`, "Notes as a projection over Files"; the
desktop list's own items below ("Notes list at scale") wait on whether it
goes too.

## Onto the design system

What is still drawn here rather than by `klaku_ui`:

- **Settings rows** (`settings_page.dart`, `_Setting`): a hand-made row with
  a control under its title. `KListRow` wants a slot for that, or a setting
  row of its own, and `KList` to set them.
- **A task's box** in a note (`markdown_spans.dart`, `MarkerSpan.checkbox`):
  its own border, corners and tap. A checkbox sized to the text it sits in,
  from the design system.
- **The web demo's desk** (`desk.dart`): its wallpaper colour and window
  shadow are its own; `KShadows.window` and a colour role.
- **A note's controls show only on hover** (`WindowBar(visible: …)`), against
  the design system's "nothing in a header hides until hovered". Decide:
  always shown, or an exception the rule names for sticky notes.

## Placement

- **GNOME Wayland positions.** A client cannot read or set its position, so
  notes reopen at the right size but wherever GNOME puts them. Plan: a small
  GNOME Shell extension the app talks to over D-Bus (move, report position,
  keep on top), as another `WindowPlatform`.
- **KDE.** Same job through a KWin script loaded at runtime over D-Bus
  (`org.kde.kwin.Scripting`); nothing for the user to install.
- **COSMIC / wlroots.** Layer-shell via `gtk-layer-shell`, which has to be set
  up before the window is shown — same timing problem as the titlebar below.
  Sway, Hyprland and niri could use their IPC instead.
- **Saved positions on screens that are gone.** Clamp a note back onto a
  monitor that exists; handle mixed DPI.
- **Always on top**, per note, once a backend can do it.

## Windows

- **Frameless on KDE and COSMIC.** `set_decorated(false)` alone gets a
  server-side title bar there. The fix is an empty GTK title bar
  (`gtk_window_set_titlebar` with an empty `GtkFixed`), which must go in
  before the window is realized — and `RegularWindowControllerLinux` realizes
  in its constructor. Needs a different way of creating note windows.
- **GObject criticals.** Each window logs `invalid (NULL) pointer instance` /
  `g_signal_connect_object` assertion from inside Flutter's window setup.
  Harmless so far; find out where.
- **Raising an open note** on Wayland may only flag it as wanting attention
  rather than focus it, without an `xdg_activation_v1` token.
- **Dies under X11 here.** With `GDK_BACKEND=x11`, the app exits within
  seconds with `GLXBadDrawable` or `BadAccess` (X errors from GTK/GLX).
  Seen as far back as 0c4f743, so not from the markdown or single-instance
  work; native Wayland runs fine. Find out whether it is this machine or the
  windowing API's X11 path.
- **macOS and Windows** still use system frames and system placement. Need
  their own `WindowPlatform`: frameless, `setFrame`/`SetWindowPos`, window
  level / `HWND_TOPMOST`; on macOS decide Spaces and Dock vs menu bar.

## Notes

- **Markdown, next steps.** Notes are markdown, drawn as Obsidian's live
  preview: markers are drawn at no size except around the caret
  (`lib/src/domain/markdown`, `ui/core/markdown_spans.dart`), so the file
  stays exactly what was typed. A `-` is drawn as a dot and `[ ]` as a
  checkbox you can tick, each a widget standing in for one character. Ctrl+B /
  Ctrl+I wrap the selection; Enter carries a list or quote on. Still to do:
  - Tab / Shift+Tab to indent and outdent a list item.
  - Later, if ever: draw blocks the caret is not in as widgets (tables as
    grids, images), the block holding the caret staying editable source, as
    Obsidian does. Obsidian is better at this; a sticky note needs it least.
  - `[[wiki links]]` and backlinks: an inline node, then an index of titles
    in `NoteBook` that survives renames.
  - Reference links (`[a][1]`), setext headings and indented code are read
    as plain text.
- **Undo after delete** rather than (or as well as) the confirm dialog.

## Notes list at scale

Finding matters more than layout past a hundred notes; one column stays.

- **Search that ranks**: titles first, the match highlighted. Now a plain
  substring filter in date order.
- **Keyboard first**: type to search, arrows to move, Enter to open.
- **Some structure**: notes open on the desktop first or marked, a filter by
  colour, pinning a few to the top. Not folders or tags.
- **Build only visible cards** once someone nears a few hundred notes; the
  fixed step between cards makes a `ListView.builder` easy.
- **Columns when widened**: let a wide list window flow into columns.

## Using it daily

- **Try it by hand for a few days.** Markdown editing has only been checked
  in tests and headless renders: caret, ticking checkboxes, IME, undo.
- **Keyboard basics**: Ctrl+N new note, Ctrl+W close, Ctrl+Shift+L list.
  Check which exist.
- **A global new-note shortcut.** For v0.1, instructions for a GNOME custom
  shortcut running `klaku-notes --new`.
- **Positions on GNOME** need X11 (XWayland) until the Shell extension under
  Placement exists, and the app dies under X11 here (see Windows).

## Release (v0.1, Linux)

Groundwork every route needs:

- **GPL-3.0-only or -or-later.** `LICENSE` is GPL-3.0; say which in the
  README and metainfo (SPDX). GNU recommends or-later.
- **Icon**: an SVG and PNGs (16 to 512), named `org.klaku.Notes`.
- **AppStream metainfo** (`org.klaku.Notes.metainfo.xml`): summary,
  description, screenshots, releases, licence, content rating, launchable.
- **README** in place of the Flutter template: what it is, a screenshot,
  install, where notes and settings live, the markdown it reads, the desktops
  it supports, and that it rides on Flutter's experimental windowing API (so
  builds pin Flutter).
- **Version 0.1.0** and a changelog.
- **CI**: `flutter analyze` and `flutter test` on every push, Flutter pinned
  to the flake's (3.47.4).

Packaging, in order:

1. **Nix flake package** (`packages.default`, `flutter.buildFlutterApplication`
   from `pubspec.lock`), installing the desktop entry, icon and metainfo into
   `share/`. For NixOS and home-manager; elsewhere Nix-built GUI apps need
   nixGL. Fix autostart first: under `/nix/store` the entry must run
   `klaku-notes` from PATH, not a store path that the next update removes.
2. **GitHub release**: a tarball (or AppImage) built by CI with plain Flutter
   on an older Ubuntu, never Nix-built (store paths would not run elsewhere).
   An AppImage's autostart entry must point at `$APPIMAGE`.
3. **Flathub, later.** The sandbox needs design, not only a manifest:
   - Notes folder: `--filesystem=~/Notes`; another folder through the file
     chooser portal, whose paths the folder watch may not follow.
   - Start at login through the Background portal; `~/.config/autostart` is
     out of reach.
   - An offline build: Flutter and pub packages vendored.
   - Verify the id: `klaku.org/.well-known/org.flathub.VerifiedApps.txt`.
   - Settings shared across the suite would not cross sandboxes.

After installing:

- **"Open with Klaku Notes"** comes with the installed desktop entry.
- **GNOME search provider, maybe.** Over GNOME's own search it would open a
  note in Klaku rather than a text editor, and find notes localsearch does
  not index (`~/Notes` is not, by default). It costs a D-Bus service and
  files installed system-wide, and is GNOME only. First try the built-in
  search with `~/Notes` added to the search locations.

## Android

A note to take down, full screen, new each time the app starts, with the
settings in its menu; closing it leaves the app. Notes are found and
opened in Klaku Files. They are files in `Documents/Notes` behind
all-files access (the storage permission on Android 10 and before, with
legacy storage).

- **Tried on an LG G7 (Android 10)**: access, opening and writing a note,
  the keyboard over a long one, Back, settings, an empty note not kept.
  Still to try: typing on the keyboard by hand (adb's keys put it in
  hardware mode), the folder watch on shared storage (inotify through
  Android's FUSE) with Syncthing alongside, and Android 11's all-files page.
- **The notes folder in settings** reads `/storage/emulated/0/Documents/Notes`;
  show it from shared storage, `Documents/Notes`, as the desktop shows `~`.
- **The access screen's status bar** is grey rather than the page's: it has
  no `AnnotatedRegion`, which the other pages get from `MobileApp`.
- **Choosing the notes folder** is a typed path on Android; the system
  picker gives a content URI, not a folder. Turn a tree URI's
  `primary:Documents/Notes` into a path, or write a picker of our own.
- **Google Play** reviews all-files access by declaration. Obsidian is on
  Play with it as a "document management app" (its Android help page), the
  case to make here too; F-Droid has no such rule. Should it be refused, or
  for an app that asks for less: notes through the Storage Access Framework,
  a `package:file` `FileSystem` over content URIs under `NoteFiles`, with no
  folder watch (rescan on resume) and no atomic rename.
- **Share to Klaku Notes** (`ACTION_SEND` text) to start a note from any
  app; a quick-settings tile or launcher shortcut for a new note.
- **A home-screen widget** showing a note: the sticky note, on a phone.
- **Icon** for the launcher (adaptive, from the same SVG as the desktop's)
  and a release signing key; now the Flutter defaults.

## Web demo

The desktop app on a desk in the page (`lib/main_web.dart`, `lib/src/desk`),
on the Notes page of klaku.org, built by Netlify with Flutter from
`site/plugins/flutter`.

- **The first deploy is untested.** Rehearsed locally from a clean checkout,
  not on Netlify. Check that the local plugin path in `netlify.toml` resolves
  from the base (`site/`), and that Netlify keeps the cache: Flutter and what
  the build fetches come to 2.4 GB. If it is not kept, builds download
  Flutter each time (about a minute more); trim what is cached (the SDK's
  `.git`, artifacts for other platforms) before anything else.
- **Icons**: the demo's tab icon and manifest icons are Flutter's defaults
  (`web/`), and the site has no favicon at all.
- **The poster** (`site/src/notes/demo-poster.png`, shown on phones) is a
  screenshot of the demo; take it again when the look changes.
- **The desk** is a sketch of a window manager: no switching windows from the
  keyboard, no close from the desk itself, menus and dialogs kept inside
  their window, and one `MaterialApp` per window.
- **For the suite**, when a second app wants a demo: a `DeskApp` hook per app
  (name, icon, launch), an `apps/demo` with one desk and a dock of them, and
  the desk with `WindowPlatform`, `WindowRole` and `NoteEdge` (renamed for
  windows) moved to `packages/`.
- **A real web app, if ever**: notes in the browser's private file storage
  (an OPFS `FileSystem` for `package:file`, under the same `NoteFiles`), the
  Android layout rather than the desk, the notes kept in step across tabs
  over `BroadcastChannel`, settings in `localStorage`.

## Browser extension

On the `extension` branch, with its own open work in its `todo.md`.

## Riding on an experimental API

Flutter's windowing API is `@internal` and enabled by setting
`isWindowingEnabled` in `main()`. It can change in any release, patch versions
included; check it whenever the flake's Flutter moves.
