# klaku_app

What every Klaku app is built on: its description, the platform it runs on,
its root widget, its view models, settings and commands. An app imports
`package:klaku_app/klaku_app.dart`, which re-exports the design system
(`klaku_ui`), the window (`klaku_window`) and the commands (`klaku_agent`).
Before writing a helper in an app, look here.

## An app, in short

```dart
// lib/notes.dart: the app, described once.
final notesApp = KlakuAppSpec<NotesEnvironment>(
  id: 'notes',
  appId: 'org.klaku.Notes',
  title: 'Klaku Notes',
  uses: const {},                       // capabilities, as Capability.camera
  environment: notesEnvironment,        // its services, from the platform
  commands: (environment) => environment.settings.commands(),
  strings: NotesStrings.delegate,       // its words, from lib/l10n
  entries: {'main': (start) => AppRoot.home(HomePage(viewModel: HomeViewModel(start.environment)))},
);

// lib/main.dart
void main() => runKlakuApp(notesApp);
```

A page is a `ViewModelScope` over a `KViewModel`; a view draws from values.
`klaku dev new-app <id> "<Title>"` (the `new-app` skill) writes all of
this for a new app, and the `new-screen` skill adds screens.

## What the platform gives

`KlakuPlatform.current(id)` chooses the platform once; an app's environment
factory takes it and adds the services only that app needs, choosing them
by `platform.kind` and `platform.uses(…)`. Nothing else in an app asks
which platform it is on, but a view laying itself out (`testAppRules`
holds that).

| | Linux | Android | Web | macOS, Windows | Tests (`KlakuPlatform.memory`) |
|---|---|---|---|---|---|
| `fs` | the disk | the disk | memory | memory, for now | memory |
| `folders.config` | `$XDG_CONFIG_HOME/klaku/<id>` | `filesDir/config/klaku/<id>` | memory | memory, for now | `/config/klaku/<id>` |
| `appearance` | the XDG portal's accent and contrast, followed | Android 12's palette, read as the app resumes | none | none | none, or a test's own |
| `settings` (`KlakuPrefs`) | `$XDG_CONFIG_HOME/klaku/settings.json`, followed | the app's own copy | memory | memory | memory |
| `window` | the app's window, frameless where the runner opens it so | none to move | none, or the web desktop's | the system's frame | a `FramedWindow` |

`forApp` gives an app hosted in another's process, as the web desktop
hosts Files, its own id and folders on the same file system, appearance and
settings. The Android half is this package's plugin, called through what
Pigeon generates from `pigeons/klaku_host.dart` (`dart run pigeon --input
pigeons/klaku_host.dart` after changing it; the pre-commit hook checks the
generated files are current).

## Capabilities

What an app needs beyond what every app gets. It declares them in its spec
(`uses`), and its environment asks `platform.uses(…)` before using one,
which answers whether this platform has it, and throws where the spec did
not declare it, so `testAppSpec` catches an undeclared use. Nothing stops a
process at run time: the declaration is checked by tests.

| `Capability` | Where | Android permissions | Used by |
|---|---|---|---|
| `sharedStorage` | Android | all-files access, and storage before Android 11 | Files |
| `installedApps` | Android | | Files |
| `wallpaper` | Android | | Files |
| `camera` | Android | from the scanning plugin | Connect |
| `connect` | Linux, Android | network, a foreground service, notifications, starting at boot | Connect |
| `textInput` | Android | | Keyboard |
| `windows` | Linux | | Desktop |

## The kit

- **`KlakuAppSpec` and `runKlakuApp`**: an app's id, reverse-DNS id,
  title, capabilities, environment, commands, words, and its root for each
  Dart entry point (`AppRoot.home`, or `AppRoot.routes` with its
  navigator; either may wrap every screen with a `builder`). A second
  entry point, as Files' `homeMain`, is a one-line function with its
  `@pragma('vm:entry-point')`. On the web, `runKlakuApp` makes right-click
  the app's own. A host builds an app with `spec.app`.
- **`KlakuApp`**: the root widget `spec.app` builds: the design system's
  `KApp`, open to agents by its `id` (`KlakuAgent.listen`, when started with
  `KLAKU_AGENT=1`), in the system's accent and contrast (Klaku blue where
  there is none, the design system holding any accent to its contrast),
  and as Klaku's own settings say, followed as they change.
- **`KViewModel` and `ViewModelScope`**: what every view model shares
  (`start`, safe to call twice; typed `notices`; work tracked by key with
  `run` and `running`; nothing told after `dispose`), and the page that
  builds from one as it changes, shows its notices as toasts, binds its
  commands' keys and offers its commands to agents: made, started and
  disposed by the scope, or given to it with `.value` by whoever owns it.
  A toast's notice type is written on its parameter
  (`(context, FilesNotice notice) => …`), which is how Dart knows it.
- **`Prefs`**: a settings file of typed keys (`BoolPref`, `StringPref`,
  `StringsPref`, `ChoicePref`), each with its default and a description,
  listed once as constants. It reads leniently, writes a key at a time
  merged into the file as it is then, in order, tells each write that
  fails (`failures`), and follows the file as another process, or another
  `Prefs` over it in this one, changes it (`JsonFile.changes`). Every key
  is a command (`commands`: `setting_<key>`, `set_<key>`). Klaku's own
  settings, shared by every app, are `KlakuPrefs` on
  `KlakuPlatform.settings`.
- **Commands**: `klaku_agent`'s `AppCommand`, what an app can do by name,
  with typed arguments (`StringArg`, `IntArg`, `BoolArg`, `EntityArg`), the
  schema of its answer, what it does to the world (`CommandEffect`) and
  its keys. A view model's are there while its scope is; the app's own
  come from its spec, with Klaku's settings'. An agent's call to one that
  destroys waits for the person to agree.
- **`AskForAccess`**: a gate showing what it guards once the system gives
  an access the app needs, and until then a screen asking for it, checked
  again as the app resumes; whether it was given is known before the first
  frame, so an app that has it never shows the asking screen.
- **What an app keeps**: `JsonFile`, a file read leniently and written
  atomically (`writeAtomically`), whose `changes` tell this process's
  writes at once and another's by watching its folder; `configHome`, the
  XDG config folder; `FolderLayout`, what a folder keeps about its files
  in its hidden `.layout.json` (each tile's size, colour and place),
  shared by every app that shows them and written by `FolderLayoutFile` as
  a change to the file as it is then.

## Tests

Every app runs, from its folder:

- `testAppSpec` (`package:klaku_app/testing.dart`), in `spec_test.dart`:
  its environment made on a memory platform for each kind it runs on, its
  entries started, and its Android manifest asking for what its
  capabilities need.
- `testAppRules` (`klaku_ui`), in `layering_test.dart`: its views reach no
  view model, page, data or platform; no look and no word of its own in
  its UI code; no platform asked outside its services and views; no
  platform channel by hand.
- `testStrings` (`klaku_ui`), in `strings_test.dart`: its words generated
  from its ARB files as checked in, each in every language.
- `expectAgentReady` and `expectCommands` (`klaku_agent`), in
  `agent_test.dart`: its screens usable by an agent, and each command
  doing what it says.

Nothing is read under `flutter test`; a test gives `KlakuApp` a
`KlakuPlatform.memory`, with an `AppearanceSource` of its own where it
needs one. `test/app_test.dart` reads a portal over a real bus, in process.
`test/new_app_test.dart` checks `tool/new_app.dart`; `flutter test --tags
slow` there makes a whole app in a worktree and tests it.

## Decisions

Each with its reason; changing one is a decision too, recorded here.

- **This package is the SDK; there is no other.** It is already every
  app's root and depends on `klaku_ui`, `klaku_window` and `klaku_agent`;
  another package would be one more to version and import. What agents
  need lives in `klaku_agent`, which this package depends on.
- **Dependency injection is constructor injection.** A view model takes
  its environment, an environment takes the platform. No service locator
  and no reactive container: a test builds a view model with a memory
  platform and a constructor call.
- **Two tiers of services.** The platform holds what more than one app
  needs and what differs by platform; an app's environment holds what only
  it needs. A service moves here when a second app needs it, and not
  before: `AppFolders` has the config folder alone until an app needs a
  state, cache or data folder.
- **Linux services go through XDG portals where one exists**, as the
  appearance does, so packaging the apps in a sandbox costs nothing.
- **Files stay where they are on disk.** `AppFolders.config` is each
  app's settings' folder as it was before there was one; the keyboard's
  files on Android were moved once, by Kotlin, before Dart runs.
- **View models are `ChangeNotifier`s, with notices of their own sealed
  types and never sentences**, which their pages word: what lets every
  app be translated, and keeps words out of view model tests.
- **Commands, not intents**: Flutter's own `Intent` is another thing. A
  command's description is English, for agents; its label is the
  person's language. `klaku agent mcp` serves one tool per command,
  `<app>_<command>` (Claude's API allows no dots in a tool's name), with
  hints from its effect, and tells the client as apps come and go.
- **Words are ARB files and `flutter gen-l10n`**, the generated Dart
  checked in, in `lib/src/l10n/generated`, which the analyzer and the
  format hook leave alone.
- **Platform channels are Pigeon's**, so a call that one side changes and
  the other does not fails to compile, not on the phone. Its Kotlin calls
  into Dart are suspending functions, run in a scope the activity or
  service cancels.
- **Not adopted:** go_router, while the apps have a screen or two each and
  no addresses; freezed or other code generation for state classes, whose
  `copyWith` and `==` cost little by hand.

The plugin still applies the Kotlin Gradle plugin, as the apps do
(`android.builtInKotlin=false`, from Flutter's template): Flutter warns that
a future release will want built-in Kotlin, which means the apps and this
plugin moving together, the plugin dropping `kotlin-android`.
