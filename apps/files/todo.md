# Todo

## First version

- **Dragging on a phone's list**: a row is held for its menu, so moving
  there is "Move to…" alone; tiles go into a folder's tile, and rows in
  the window onto a folder, the trail or a place.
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
