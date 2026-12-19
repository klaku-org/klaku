# Todo

## Notes as a projection over Files

Files is the main app, and the others are projections over its folders: a
note is a file Files shows, opens and lets you edit where it sits. Notes'
own list duplicates the notes folder seen in Files, so it goes. For now
Files builds the projections in, from shared packages; how an app built on
its own would put its tile in Files (a description, its own surface) is
decided later, behind the same small interface.

1. **One store for what a folder keeps about its files**: the colour, size
   and place of each tile, in the folder's `.layout.json`, shared through
   `klaku_app` (`FolderLayout`, `FolderLayoutFile`). Notes keeps a note's
   colour there, so Files and Notes show the same one.
2. **`package:klaku_notes/notes.dart`**: what Files needs of Notes, as the
   desktop takes Files and the Calculator from `files.dart` and
   `calculator.dart`. A store any app can open over any folder and a
   note's tile summary (`markdownSummary`) are there; the note view, which
   already fills whatever bounds it is given, and a host for it come with
   step 3.
3. **Files hosts notes** through `NoteFolder` and `OpenNote`. Done: a
   markdown file's tile summarized by Notes, and in the window, among
   tiles, a note edited in its tile, drawn large while it is. Still to do:
   "New note" opening a live note in place where the cell was held
   (nothing written until it has text), in place of `FolderFiles.newNote`
   and its empty `Untitled.md`; and on a phone, a note opened over the
   folder as a page of Files' own rather than in the Notes app.
4. **Notes' Android list deleted**; Notes opens a note.
5. **One hosting interface in `klaku_window`**, served by the desktop's
   windows and by Files' grid; Notes' own desk goes (`apps/desktop/todo.md`,
   "On the web").

## First version

- **Dragging on a phone's list**: a row is held for its menu, so moving
  there is "Move to…" alone; tiles go into a folder's tile, and rows in
  the window onto a folder, the trail or a place.
- **On the phone**: run on the G7 (Android 10): the storage permission,
  folders, the watch, tiles and list, opening in another app through
  `OpenProvider`, the trash in `.Trash` and its undo all work. Not yet
  tried on Android 11 or later, where it asks for all-files access in
  settings instead.
- **Places on a phone**: the phone has no sidebar, so its places, the
  trash among them, and kept folders cannot be reached; only the trail up
  from where it opens. A places page, or the trail's first step as a menu
  of them.
- **Draw home at once.** The launcher, measured on the G7 (release build,
  2026-12-09): a cold start showed in about 1.05 s, and its 62 apps were
  ready some 2 s after that, every icon drawn to a PNG first. Keep the
  apps and their icons in a file, draw from it at once, and read them again
  behind it; a pinned app's tile has only the generic mark till then.
- **One-colour icons** come only from Android 13; the G7 has none, so
  every icon shows as it ships. Look at a tinted home on a newer phone.
- **The status bar and edge to edge** on a phone: the bar's icons on a dark
  theme, and drawing under the bars.
- **Arranging home on the phone**: judge on the G7 by hand how long the
  hold is (`KTileBoard.hold`, 400 ms), the rest before others make way
  (`settle`, 120 ms), the glide, and the scroll at the edges.
- **Work profile**: `LauncherApps` gives a work profile's apps too; a
  "work" pivot.
- **Devices**: a device's own icon (a card, a phone, a disk).
- **An icon of its own**: Files shows Flutter's on the phone, in its apps
  and pinned.
- **Icons as SVG**: the icon theme's scalable icons are not drawn yet,
  only its PNGs, so many apps show the generic mark.

## Later

- **The wallpaper elsewhere**: on the Linux desktop, the desktop's
  background (GNOME's for now, the Klaku desktop's later), through the same
  `Wallpaper`. A live wallpaper on a phone is not drawn: home shows the
  picture Android hands over instead.
- **Klaku's settings on a phone** are each app's own, as Android keeps
  apps apart: transparency turned off on home is not off in Notes. One
  place for them all (a Klaku settings app, or a provider every app reads).
- **Live tiles** where home has the data itself: the calendar's next
  thing, what is playing (a media session), notification counts, Klaku's
  own apps.
- **Search across more than apps**: people, notes, settings, a sum.
- **Tabs in the window**, a folder each (the canvas
  "Files window header", board I): the tabs take the top row, and the
  trail and the folder's commands go down into a row of their own.
- **People**, a pivot of home.

## Open questions

- What a widget is as a file (`Weather.widget`, or a `.desktop` with
  `Type=Widget`), and how it draws live on its tile.
