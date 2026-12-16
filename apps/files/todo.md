# Todo

## First version

- **Dragging tiles**: a table's rows drag onto a folder, the trail and
  the sidebar; tiles do not, as a tile held lifts to be arranged. A tile
  let go over a folder's tile could go into it (`KTileBoard`). On a
  phone, a list's row is held for its menu, so moving there is "Move
  to…" alone.
- **On the phone**: try it on the G7 (all-files access, opening files in
  other apps through `OpenProvider`, the trash in `.Trash`); kept places
  and "Keep in the sidebar" have no place on a phone yet.
- **Home on Android**: Files chosen as the home app, `HomeView` over
  `Documents/Desktop`; apps listed and opened as the launcher does
  (`LauncherApps`), then the launcher retired.
- **Devices**: a device's own icon (a card, a phone, a disk).
- **Icons as SVG**: the icon theme's scalable icons are not drawn yet,
  only its PNGs, so many apps show the generic mark.

## Open questions

- What a widget is as a file (`Weather.widget`, or a `.desktop` with
  `Type=Widget`), and how it draws live on its tile.
- How an Android app is a file on the desktop (`X-Klaku-Android=` in a
  `.desktop` file?).
- Whether every app is a pivot of home, or a folder of `.desktop` files.
- Taking a thing off the desktop: where does the file go?
