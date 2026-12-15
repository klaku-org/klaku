# Todo

## First version

- **Folders read.** A `FolderStore` over `package:file`, as Notes' is:
  what is in a folder as `Entry`s (a note's title and first lines, a
  folder's count and first things, a picture drawn small, an app from its
  `.desktop` file), watched as it changes; sorted and searched.
- **Where tiles sit**, kept in a hidden `.layout.json` in each folder, so
  the arrangement travels with the files; for each count of columns, as
  the launcher's start keeps it.
- **The pages and view models** over the views: a folder a route, gone
  into and back out of; the trail's paths; the sheet an empty cell held
  opens (`showKSheet` with `AddHereView`); a window on Linux
  (`klaku_window`'s `AppWindow`).
- **Home on Android**: Files chosen as the home app, `HomeView` over
  `Documents/Desktop`, all-files access asked for as Notes asks; apps
  listed and opened as the launcher does (`LauncherApps`), then the
  launcher retired.
- **Moving things**: dragging a tile onto a folder, a step of the trail or
  a place in the sidebar (`KDraggable`, `KDropTarget`); a tile held lifts
  to be arranged, so a drag out of the board needs working out.

## Open questions

- What a widget is as a file (`Weather.widget`, or a `.desktop` with
  `Type=Widget`), and how it draws live on its tile.
- Whether every app is a pivot of home, or a folder of `.desktop` files.
- Taking a thing off the desktop: where does the file go?
- A menu stays open when back is pressed (it is not a route); back should
  close it first.
