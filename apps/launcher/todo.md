# Todo

## First version

- **Keep start.** The pinned tiles, their sizes and colours are lost when
  the launcher is closed; keep them as a file, as Notes keeps its settings
  (`klaku/launcher`).
- **Measure on a phone.** `adb logcat -s KlakuLauncher` says how long the
  first frame took after the activity was made, and how many apps have a
  one-colour icon. Draw from a kept list of apps first if the start is slow.
- **Tiles in order.** Move a tile by dragging it, as Metro's start did.
- **Apps installed and removed** while home is showing (`LauncherApps`'
  callback), not only on coming back to it.
- **Work profile**: `LauncherApps` gives a work profile's apps too; a
  "work" pivot.
- **An icon** of its own, and a page on klaku.org.

## Later

- **Live tiles** where the launcher has the data itself: the calendar's next
  thing, what is playing (a media session), notification counts, Klaku's
  own apps.
- **Search across more than apps**: people, notes, settings, a sum.
- **People**, the third pivot.
