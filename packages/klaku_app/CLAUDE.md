# klaku_app

**`KlakuPlatform`**, what every app is given by the platform it runs on
(`lib/src/platform.dart`, chosen in `platform_io.dart` or
`platform_none.dart`; its Android half is the plugin, through the calls
Pigeon generates from `pigeons/klaku_host.dart`). **`KlakuApp`**, every
app's root: the design
system's `KApp`, open to agents by its `id`, in the system's accent and
contrast (the XDG portal over D-Bus on Linux, the palette on Android, by
its plugin), and as Klaku's own settings say (`KlakuPrefs`, in
`klaku/settings.json` under `~/.config`, or the app's own files on
Android: whether surfaces may be frosted), followed as they change. Also
what every app keeps files and asks for access with (`JsonFile`,
`FolderLayout`, a folder's `.layout.json` shared between apps,
`configHome`, `AskForAccess`).
What every part is and does, the platform's services by OS, the
capabilities and the decisions behind it all: `README.md`. Open work in
`todo.md`.
