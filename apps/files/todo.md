# Todo

## First version

- **Dragging tiles**: a table's rows drag onto a folder, the trail and
  the sidebar; tiles do not, as a tile held lifts to be arranged. A tile
  let go over a folder's tile could go into it (`KTileBoard`). On a
  phone, a list's row is held for its menu, so moving there is "Move
  to…" alone.
- **Choosing in the table**: rows tick from the header's box only once
  something is chosen; Ctrl and Shift with a click, as every file
  manager has them.
- **The phone's pages**: a folder a route, gone into and back out of,
  over `FolderView`; all-files access asked for as Notes asks.
- **Home on Android**: Files chosen as the home app, `HomeView` over
  `Documents/Desktop`; apps listed and opened as the launcher does
  (`LauncherApps`), then the launcher retired.
- **Kept places**: folders pinned to the sidebar, in a settings file.
- **Devices**: eject (`udisksctl unmount`); a device's own icon.
- **Icons as SVG**: the icon theme's scalable icons are not drawn yet,
  only its PNGs, so many apps show the generic mark.
- **A web demo** (`main_web.dart`) over the sample home, as the other apps
  have: `main.dart` imports the desktop's environment, which the web cannot
  compile.

## Open questions

- What a widget is as a file (`Weather.widget`, or a `.desktop` with
  `Type=Widget`), and how it draws live on its tile.
- How an Android app is a file on the desktop (`X-Klaku-Android=` in a
  `.desktop` file?).
- Whether every app is a pivot of home, or a folder of `.desktop` files.
- Taking a thing off the desktop: where does the file go?
- A menu stays open when back is pressed (it is not a route); back should
  close it first.
