# Todo

- **A state folder.** `stateHome` beside `configHome`: `$XDG_STATE_HOME`,
  or `~/.local/state`, added to `AppFolders` by the first app that
  remembers where its windows were, or what was open.
- **macOS and Windows folders.** `KlakuPlatform.current` gives both a
  memory platform. Settings belong in `~/Library/Application Support` and
  `%APPDATA%`, state in `%LOCALAPPDATA%`; decide them in
  `platform_io.dart`, and nowhere else, when either is supported.
- **Klaku's own settings on a screen.** `KlakuPrefs` is shared by every
  app but shown only in Files' home settings. A settings app, or a section
  in each app, drawn from the keys' descriptions; decide before a second
  shared setting is added.
- **Services through portals.** Opening a file or a URI, choosing a file
  and notifications move here when a second app needs one, through the XDG
  portal on Linux.
