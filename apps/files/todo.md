# Todo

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
- **Retire the launcher**: Files is home on the G7 (`HomePage`: the desktop
  in `Documents/Desktop`, every app a swipe across, an app pinned as a
  `.desktop` file with `X-Klaku-Android=`). Before the launcher goes: the
  apps kept to draw at once (the launcher's todo has the timings), and a
  work profile's apps.
- **Devices**: a device's own icon (a card, a phone, a disk).
- **An icon of its own**: Files shows Flutter's on the phone, in its apps
  and pinned.
- **Icons as SVG**: the icon theme's scalable icons are not drawn yet,
  only its PNGs, so many apps show the generic mark.

## Open questions

- What a widget is as a file (`Weather.widget`, or a `.desktop` with
  `Type=Widget`), and how it draws live on its tile.
