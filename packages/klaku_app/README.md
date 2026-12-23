# klaku_app

Every Klaku app's root, `KlakuApp`: the design system's `KApp`, with what a
Klaku app has that the design system does not do itself.

- **Open to agents** by its `id` (`calculator`): `KlakuAgent.listen`, when
  the app is started with `KLAKU_AGENT=1`.
- **In the system's accent**: the XDG desktop portal's `accent-color` on
  Linux, read over the session bus and followed as it changes; Android 12's
  palette, read by this package's plugin each time the app comes to the
  front. Klaku blue where the system has none, and an app's own `accent`
  over either. The design system holds any accent to its contrast.
- **At the system's contrast**: the portal's `contrast` on Linux; Flutter
  tells the rest.
- **The app, described once**: `KlakuAppSpec`, an app's id, reverse-DNS
  id, title, the capabilities it uses (`Capability`), how its environment
  is made from the platform, and its root for each Dart entry point
  (`AppRoot.home`, or `AppRoot.routes` with its navigator). `runKlakuApp`
  runs it on the platform it finds; a host builds it with `spec.app`.
  `package:klaku_app/testing.dart`'s `testAppSpec` makes its environment
  on a memory platform for each kind it runs on, refusing a capability
  it did not declare (`KlakuPlatform.uses`), and checks its Android
  manifest asks for what its capabilities need.
- **The platform it runs on**: `KlakuPlatform`, chosen once by
  `KlakuPlatform.current(id)`, gives every app its file system and
  folders (`AppFolders`: `klaku/<id>` under `$XDG_CONFIG_HOME`, or under
  `config` in the app's private files on Android), the system's
  appearance, Klaku's settings and its window. `KlakuPlatform.memory`
  keeps all of it in memory, for tests and the web demos, and `forApp`
  gives an app hosted in another's process its own folders. Its Android
  half is this package's plugin, called through the API Pigeon
  generates from `pigeons/klaku_host.dart` (`dart run pigeon --input
  pigeons/klaku_host.dart` after changing it; the pre-commit hook checks
  the generated files are current).
- **Its settings**: `Prefs`, a settings file of typed keys
  (`BoolPref`, `StringPref`, `StringsPref`, `ChoicePref`), each with
  its default and a description, which an app lists once as constants.
  It reads leniently, writes a key at a time merged into the file as it
  is then, in order, and follows the file as another process, or another
  `Prefs` over it in this one, changes it (`JsonFile.changes`).
  Klaku's own settings, shared by every app, are a `Prefs` of
  `KlakuPrefs` on `KlakuPlatform.settings`, in `klaku/settings.json` in
  the shared config folder.
- **Its view models and pages**: `KViewModel`, what every view model
  shares (`start`, typed `notices`, work tracked by key with `run`, and
  nothing told after `dispose`), and `ViewModelScope`, which builds a
  page from its view model as it changes and shows its notices as
  toasts: made, started and disposed by the scope, or given to it with
  `.value` by whoever owns it.
- **What it can do, by name**: `klaku_agent`'s commands, re-exported.
  A view model's `commands` are there while its `ViewModelScope` is,
  their keys bound; the app's own come from its spec, and every settings
  key is a command (`Prefs.commands`: `setting_<key>`, `set_<key>`),
  Klaku's own among every app's. An agent's call to one that destroys
  waits for the person to agree (`agentAsks`).
- **What an app keeps**: `JsonFile`, a settings or layout file read
  leniently and written atomically (`writeAtomically`), and `configHome`,
  the XDG config folder; `FolderLayout`, what a folder keeps about its
  files in its hidden `.layout.json` (each tile's size, colour and place),
  shared by every app that shows them and written by `FolderLayoutFile` as
  a change to the file as it is then; `AskForAccess`, a gate showing
  what it guards once the system gives an access the app needs, and until
  then a screen asking for it, checked again as the app resumes (an
  `AppRoot`'s `builder` puts it around every screen).

Nothing is read under `flutter test`; a test gives `KlakuApp` a
`KlakuPlatform.memory`, with an `AppearanceSource` of its own where it
needs one, and changes Klaku's settings through its `settings`.
`test/app_test.dart` reads a portal over a real bus, in process.

The plugin still applies the Kotlin Gradle plugin, as the apps do
(`android.builtInKotlin=false`, from Flutter's template): Flutter warns that
a future release will want built-in Kotlin, which means the apps and this
plugin moving together, the plugin dropping `kotlin-android`.
