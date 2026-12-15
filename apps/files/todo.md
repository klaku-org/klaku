# Todo

## First version

- **Where tiles sit**, kept in a hidden `.layout.json` in each folder, so
  the arrangement travels with the files; for each count of columns, as
  the launcher's start keeps it. Tiles are packed in order until then.
- **Moving things**: there is no move yet (`onMove` is left out). Drag a
  tile or a row onto a folder, a step of the trail or a place in the
  sidebar (`KDraggable`, `KDropTarget`); a tile held lifts to be
  arranged, so a drag out of the board needs working out. Then a folder
  to move to, for the keyboard and a screen reader.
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
