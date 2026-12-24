# Klaku Files

**Klaku Files**, a file manager of tiles that is also a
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
app that opens it), Dart and the activities calling each other through
what Pigeon generates from `pigeons/android.dart` (`dart run pigeon
--input pigeons/android.dart` after changing it); the web demo is the window over a home kept in memory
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
`Opener` (`xdg-open`, or a `.desktop` file's `Exec=`), and the
`Wallpaper` behind home (`AndroidWallpaper`, the system's, drawn by
`klaku_ui`'s `KWallpaper`); `FolderStore` is
the folder open, read again as it changes. Its words are `lib/l10n`'s ARB files, English and
German, generated into `lib/src/l10n/generated` by `flutter gen-l10n`
(`l10n.yaml`) and read through `stringsOf`; its notices are a sealed
`FilesNotice` and a folder's refusals a `FolderFilesProblem`, both worded
by the views (`noticeToast`). Run with `klaku dev run files`;
on a phone, `flutter run` from `apps/files`, then choose it as the home
app. Open work in `apps/files/todo.md`. The design is the canvas "Klaku Files
as home".
