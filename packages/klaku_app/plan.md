# The app SDK

Klaku is a suite of apps written by one person working with an LLM. Each
feature added to an app should either use the SDK or add to it, so the
next app costs less than the one before. The design layer (`klaku_ui`,
`AppScreen`, the Widgetbook, goldens, agent checks, the layering rules)
already works this way. The runtime layer only partly does. `klaku_app`
has the root widget, the system's appearance, Klaku's settings, JSON
files, `configHome`, `FolderLayout` and `AskForAccess`. Starting an app,
finding its folders, keeping its settings, owning its view models and
reaching the platform are still written again in each app.

This plan grows `klaku_app` into that runtime layer. It is in ten steps.
Each one builds and passes the tests on its own.

## Where things stand

What each app writes for itself today, and what this plan replaces:

- **Platform choice in every `main.dart`.** `defaultTargetPlatform` and
  `kIsWeb` are checked in each app's `main` and environment factory.
  Adding Windows or macOS means touching every app's `main.dart` and its
  `Environment`.
- **Three ways to find the app's own folder on Android.**
  - The keyboard's own channel, `org.klaku.keyboard/dir`, registered
    twice: in `MainActivity` and in `KeyboardService`.
  - `klaku_app`'s `configDir` method on its appearance channel.
  - Files' `AndroidStorage.appDir`.

  On Linux, `configHome` is shared already. Files still reads
  `XDG_DATA_HOME` and `XDG_DATA_DIRS` itself for the trash and icons
  (`apps/files/lib/src/data/services/native_environment.dart`).
- **Three settings patterns.**
  - Files: `SettingsFile`, read and written on demand, never watched.
  - Keyboard: `SettingsStore`, a `ChangeNotifier` with a save queue.
  - `klaku_app`: `KlakuSettings` behind `SettingsSource`, watched across
    processes, but only for that one type.
- **View model ownership by hand.**
  - Who creates, starts and disposes a view model varies. Files' `main`
    awaits `start()`, `FolderPage` creates and disposes its own, and the
    rest are never disposed.
  - The notices-to-toast subscription is copied into three Files pages
    and Connect's `DevicesPage`.
  - Busy and error state is tracked by hand (`ConnectViewModel._pinging`,
    `PairState(pairing: true)`, a `_disposed` flag).
- **No description of an app.**
  - `id:` and `title:` are written four times in Files and three times
    in the keyboard.
  - The web desktop builds each hosted app's view model by hand
    (`apps/desktop/lib/main_web.dart`).
  - A launcher, `klaku apps` and the site's demos all need to know what
    an app is, and none of them can ask.
- **Localization stops at the design system.** `KLocalizations` covers
  `klaku_ui` in English and German. The apps hard-code English. View
  models and environments write user-facing sentences themselves
  (`'Could not eject ${place.name}: $e'`, `'through a relay'`,
  `'Could not forget $name: …'`, `ConnectEnvironment.notRunning`).
- **Untyped channels.** Eleven `MethodChannel` and `EventChannel` names
  in the apps (seven in Files, three in the keyboard, one in Connect),
  and one in `klaku_app`, are matched by hand to Kotlin. A typo or a
  changed argument fails at run time on the phone, not in
  `flutter analyze`.
- **No way to make an app.** A new screen has a skill. A new app touches
  the workspace, `cog.toml`, the runners, `MainActivity`, `views.dart`,
  the layering test, the test config, the agent test, the Widgetbook,
  its `CLAUDE.md` and the root docs, all by hand.
- **Agents act by pressing.** `klaku_agent` reads the semantics tree and
  presses nodes. An app has no way to say what it can do, so an agent's
  actions break whenever a screen's layout changes.

## Done when

- A new app with one screen, one setting, one command an agent can call,
  and English and German strings is made with one generator command, and
  passes analysis and its tests before any hand edits. Its first goldens
  are then looked at with the `golden-review` skill.
- Adding a platform means one `KlakuPlatform` implementation, plus one
  branch in the environment factory of each app that has services of its
  own. No app's `main.dart`, view models or pages change.
- An agent can list and call every app's commands by name, and every
  command is called once in its app's tests.
- Each rule below is checked by `testAppRules`, so code that skips the
  SDK fails a test instead of relying on review.

## Decisions

Each comes with its reason. Changing one is a decision too, and is
recorded here.

- **`klaku_app` is the SDK. There is no new package.** It is already
  every app's root and already depends on `klaku_ui`, `klaku_window` and
  `klaku_agent`. A separate `klaku_sdk` would be one more package to
  version and import, with no boundary that pays for itself. From step
  4, `package:klaku_app/klaku_app.dart` re-exports `klaku_ui` and
  `klaku_window`, so an app imports one library.
- **What agents need lives in `klaku_agent`.** `klaku_app` depends on
  `klaku_agent`, not the other way round. So `AppCommand`, the command
  registry and `testCommands` are defined there, and `klaku_app`'s view
  model kit uses them.
- **Dependency injection stays constructor injection.** A view model
  takes its environment, and an environment takes the platform. No
  service locator (get_it) and no reactive container (Riverpod). Plain
  constructors are what Flutter's architecture guide recommends, they
  can be followed by reading the code, and a test builds a view model
  with a memory platform and a constructor call.
- **Two tiers of services.** `KlakuPlatform` holds what more than one app
  needs and what differs by platform. An app's `Environment` holds what
  only that app needs, and takes the platform. A service moves from an
  app into `KlakuPlatform` when a second app needs it, as
  `.claude/rules/shared-code.md` asks, and not before. For the same
  reason, `AppFolders` starts with the config folder alone. State, cache
  and data folders are added when the first app needs one.
- **An app declares what it uses, and nothing enforces it at run time.**
  `KlakuAppSpec.uses` lists the capabilities an app needs beyond the
  basics every app gets (`camera`, `sharedStorage`, `network`, and so
  on). A memory platform gives an app only what it declared, so a test
  fails if the app reaches for something else. The declaration also
  says which apps a new platform must serve, which Android permissions
  an app's manifest needs, and what a host such as the web desktop must
  give each app it hosts. Klaku's apps are ordinary Linux and Android
  processes, so nothing stops a process at run time: the declaration is
  checked by tests, not by the system.
- **Linux services go through XDG portals where one exists.** Appearance
  already does. Each service added to `KlakuPlatform` (opening a file or
  a URI, choosing a file, notifications, the camera) uses its portal
  before any tool of its own, so packaging the apps in a sandbox later
  costs nothing.
- **Platform branches live in services and views only.**
  `KlakuPlatform.current()` chooses the platform. Each app's environment
  factory, in `lib/src/data/services/`, chooses that app's own services
  by `platform.kind`. A view may still check `defaultTargetPlatform` or
  `kIsWeb` for layout and input, as the calculator does, since tests and
  the Widgetbook can override them. View models, repositories, domain
  code, pages and `main.dart` don't check the platform, and a rule
  enforces this (step 8).
- **Files stay where they are on disk.** `AppFolders.config` resolves
  every existing settings file to its current path on Linux and Android.
  The one exception, the keyboard on Android, is moved once by Kotlin
  before any Dart runs (step 1). Files' trash and icon lookup, which
  follow freedesktop.org's own folders, stay outside `AppFolders`.
  `klaku_agent` and `klaku_connect` keep reading `XDG_RUNTIME_DIR`
  themselves, since they cannot depend on `klaku_app`.
- **Every step lands without breaking a commit.** A step adds its new
  API beside the old one (`feat(klaku_app)`), moves each app in its own
  `refactor(<app>)` commit, then deletes the old API in a last
  `feat(klaku_app)!` commit. This keeps to `.claude/rules/commits.md`:
  each commit builds and passes the tests.
- **View models stay `ChangeNotifier`s.** The kit in step 3 is a base
  class and one widget, not a state management library. It uses the
  `create`/`value` ownership split from `provider`, which LLMs and
  Flutter developers already know.
- **View models and environments emit typed values, never sentences.**
  Notices are each app's own sealed types, and the page turns them into
  localized text. This is what lets the apps be translated (step 6), and
  it keeps strings out of view model tests.
- **"Commands", not "intents".** What an app can do is called a command.
  Flutter already has `Intent` and `Action` classes at the widget layer,
  and reusing the name would confuse both people and models. A
  command's keyboard shortcut is installed through Flutter's `Shortcuts`
  and `Actions`, so the two systems meet in one place. A key handled
  some other way (the desktop's Alt+Tab, which acts when Alt is
  released) stays the view's own.
- **A command's description is English. Its label is localized.** The
  description is for agents and is read by a model. The label is for
  people, in menus, the palette and tooltips.
- **Commands take and answer typed things.** An argument is declared
  with a typed descriptor that produces its JSON schema and parses its
  value, and a result declares its schema too, so the schema an agent
  reads cannot drift from what `run` reads. The things an app's commands
  act on (a file, a device, a tape entry) are `AppEntity`s, with a stable
  id, a kind and a name. A view tags each row's semantics identifier
  with its entity's id, so what an agent sees in the tree is what it
  passes to a command.
- **Every command says what it does to the world.** Its `effect` is
  `read`, `change` or `destroy`. A `destroy` command is confirmed by the
  person inside the app before it runs, whoever called it. The effect
  maps to MCP's `readOnlyHint` and `destructiveHint`, so a client can let
  reads through without asking.
- **One MCP tool per command.** Hints and output schemas are per tool in
  MCP, and a single generic tool would hide them. Tools are named
  `<app>.<command>` (`calculator.evaluate`), and the server sends
  `notifications/tools/list_changed` as apps start and stop. The
  `klaku do` command stays for clients that never refresh their tools.
- **Settings are described key by key, and each is a command.** A
  settings file is a group of typed keys, each with a default and a
  description. Writing one key never rewrites another, and every key is
  also a command an agent can read and set.
- **Commands belong to the app or to a screen.** The spec declares the
  commands that work whenever the app runs. A `ViewModelScope` adds a
  screen's own while it is mounted. Calling an app's command before the
  app runs is not in this plan, but app-wide commands are known before
  it starts, so that stays possible.
- **Strings use ARB files and `flutter gen-l10n`.** This is the standard
  Flutter route. Models know it well, plurals and placeholders come from
  ICU, and a missing translation is reported by the generator. The
  generated Dart is checked in, regenerated by `flutter gen-l10n`, and
  checked by a test that regenerating changes nothing, as
  `.claude/rules/generated.md` asks.
- **Pigeon for every platform channel.** One Dart definition per channel
  generates both the Dart and the Kotlin. A change on one side that the
  other does not match fails to compile. This is the same reason the
  desktop moved to flutter_rust_bridge (`apps/desktop/plan.md`).
- **Not adopted:** go_router, since the apps have one or two screens
  each and no URLs yet (revisit when the web desktop needs addresses);
  freezed or other code generation for state classes, since hand-written
  `copyWith` and `==` cost little and keep the build simple.

## Steps

Each step lists its API, how the apps move onto it, its tests and the
docs it changes. The API sketches show shape, not final signatures.

### 1. `KlakuPlatform`: the services every app shares

```dart
enum PlatformKind { linux, android, web, macos, windows }

abstract interface class KlakuPlatform {
  /// The platform this process runs on, for the app [id]. A memory
  /// platform on the web, under `flutter test`, and on macOS and Windows
  /// until their folders are decided.
  static Future<KlakuPlatform> current(String id);

  /// Everything in memory, for tests and the web demos. [kind] is the
  /// platform it stands in for, so an environment factory needs no
  /// branch of its own for tests.
  factory KlakuPlatform.memory(String id, {PlatformKind kind, FileSystem? fs,
      AppearanceSource? appearance, KlakuSettings settings, AppWindow window});

  String get id;
  PlatformKind get kind;
  FileSystem get fs;
  AppFolders get folders;
  AppearanceSource get appearance;
  SettingsSource get settings; // a Prefs of KlakuPrefs from step 2
  AppWindow get window;

  /// The same platform for another app hosted in this process, as the web
  /// desktop hosts Files: its own id and folders, this one's file system,
  /// appearance and settings.
  KlakuPlatform forApp(String id, {AppWindow? window});
}

class AppFolders {
  /// Shared by every Klaku app: where `klaku/settings.json` lives.
  final Directory configRoot;

  /// `<configRoot>/klaku/<id>`.
  final Directory config;
}
```

Where the folders are:

| | Linux | Android | memory |
|---|---|---|---|
| `configRoot` | `$XDG_CONFIG_HOME` | `filesDir/config` | `/config` |
| `config` | `…/klaku/<id>` | `…/klaku/<id>` | `…/klaku/<id>` |

These are today's paths for `klaku/settings.json` and Files'
`settings.json` on both platforms, and for the keyboard on Linux.
Windows (`%APPDATA%`) and macOS (`~/Library/Application Support`) are
added here when those platforms are supported, and nowhere else.

- **Android.** `klaku_app`'s plugin gets a Pigeon host API,
  `KlakuHostApi`, with `folders()` (returning `filesDir`) and `accent()`.
  It replaces the untyped `org.klaku.app/appearance` channel. This is
  the first Pigeon use in the repo, so the plugin is typed from the
  start, and step 7 follows the same pattern. `FlutterEngine(context)`
  registers plugins by default, so `KeyboardService`'s engine has the
  plugin. The hedging comments in `settings_io.dart` and
  `appearance_io.dart` that say it may not are removed.
- **`KlakuApp` takes an optional `platform`**, beside the existing
  `appearance` and `settings`, which are deleted once every app passes a
  platform.
- **Moving the apps**, one commit each. Each environment factory takes
  the platform: `filesEnvironment(KlakuPlatform)`,
  `keyboardEnvironment(KlakuPlatform)`, and so on. It reads folders from
  `platform.folders` and checks `platform.kind` instead of
  `defaultTargetPlatform`.
  - Files: `settings.json` resolves to `folders.config`, the same path as
    today on both platforms.
  - Keyboard on Linux: `folders.config` is today's
    `~/.config/klaku/keyboard`.
  - Keyboard on Android: the files are at `filesDir` today, and must
    move to `filesDir/config/klaku/keyboard`. `MainActivity` and
    `KeyboardService` are two engines in one process, so a move in Dart
    would run in both at once. `PersonalWordsStore` replaces its whole
    file on each save, so an engine that loaded before the move could
    overwrite the moved words. The move is therefore done in Kotlin, on
    the main thread, before either engine runs Dart: one
    `moveOldFiles(context)` called at the top of `MainActivity`'s
    `configureFlutterEngine` and `KeyboardService`'s `onCreate`. It
    renames `words.json` and `settings.json` only when the target is
    missing. If both exist, it keeps the target, leaves the old file
    and logs it. It is deleted after the next release, which is tracked
    in `apps/keyboard/todo.md`. `keyboard_dir.dart` and both
    registrations of the `dir` channel are deleted.
  - Connect and the desktop take the platform even though they use
    little of it yet, so every app starts the same way.
- **Tests.** Folder resolution for each kind, given an environment map.
  Under `FLUTTER_TEST`, `current` returns a memory platform. `forApp`
  keeps the settings and appearance and changes the folders. The
  keyboard's move is checked on the phone with the `phone-deploy` skill,
  over a build that has learned words, since it is Kotlin.
- **Docs.** `klaku_app`'s README and `CLAUDE.md`, each app's `CLAUDE.md`
  where it names its folders, and the root `CLAUDE.md`'s paragraph on
  `Environment`.

### 2. `Prefs`: one way to keep settings

```dart
/// One setting: its key in the file, its default, and what it means.
class PrefKey<T> {
  const PrefKey.boolean(String key, bool initial, {required String description});
  const PrefKey.string(String key, String initial, {required String description});
  const PrefKey.strings(String key, {required String description});
  const PrefKey.choice(String key, List<Enum> values, Enum initial, {required String description});
}

/// A settings file: the values of [keys], read leniently, written a key at a
/// time, and followed as other processes change them.
class Prefs {
  Prefs(JsonFile file, List<PrefKey<Object?>> keys);

  T get<T>(PrefKey<T> key);
  void set<T>(PrefKey<T> key, T value);
  ValueListenable<T> watch<T>(PrefKey<T> key);
  List<PrefKey<Object?>> get keys;

  Future<void> load();

  /// Completes once every change so far is on disk.
  Future<void> get saved;
}
```

An app lists its keys once, as constants:

```dart
abstract final class KeyboardPrefs {
  static const autocorrect = PrefKey.boolean('autocorrect', true,
      description: 'Whether an unknown word is corrected to the word clearly '
          'intended when it is finished.');
  static const all = [autocorrect];
}
```

- **What it does.** It combines the best parts of the three patterns
  above:
  - It reads leniently, so a missing or bad value takes its default.
  - `set` writes that one key, merged into the file as it is then
    (`JsonFile.merge`). Keys it does not know survive, and a change
    another process made to another key is never overwritten.
  - Writes are queued in order (from the keyboard).
  - It reloads when the file changes from another writer (from
    `FileSettings`). File events that arrive while its own writes are
    pending are ignored, so after `set(a)` then `set(b)` the event for
    `a` cannot briefly revert the value.
- **What the keys give for free.** Each key has a type, a default and a
  description, so step 5 makes every key a command an agent can read
  and set, a boolean one shows as a toggle in a menu, and a settings
  screen could later be drawn from the keys alone.
- **Change events.** `MemoryFileSystem` cannot watch files. `JsonFile`
  gets an in-process notifier keyed by file system and path, which every
  write announces, beside the file system's own watch where there is
  one. The notifier also lets the web desktop's hosted apps share one
  set of Klaku settings.
- **Moving.**
  - `KlakuSettings` becomes `KlakuPrefs.transparency` in a `Prefs` on
    `platform.settings`. `SettingsSource`, `FileSettings` and
    `MemorySettings` are deleted in the last commit.
  - Files' `SettingsFile` becomes a `Prefs` with `FilesPrefs.kept` and
    `FilesPrefs.look`, stored as today (`"look": "tiles"`).
  - The keyboard's `SettingsStore` becomes a `Prefs` with
    `KeyboardPrefs.autocorrect`. Its `AppViewModel` no longer reloads
    settings by hand on resume.
  - `PersonalWordsStore` stays as it is. It is the keyboard's data,
    with its own logic, not a preference.
- **Tests.** Lenient decoding, preserving unknown keys, a write touching
  only its key, write order under rapid `set`s, no reversion after
  `set(a)` then `set(b)`, two `Prefs` over one memory file seeing each
  other's writes through the notifier, and one test over a temporary
  folder on the real file system for its watch.
- **Docs.** `klaku_app`'s README, and the parts of each app's `CLAUDE.md`
  that name the deleted classes.

### 3. The view model kit

```dart
abstract class KViewModel<N> extends ChangeNotifier {
  /// Reads what the view model needs. Called by a `create` scope when it
  /// is made, and again by a retry, so it must be safe to call twice.
  Future<void> start() async {}

  /// Messages for the person, such as something done that can be undone.
  Stream<N> get notices;

  /// What the app can do from this view model (step 5).
  List<AppCommand> get commands => const [];

  @protected
  void tell(N notice);

  /// Runs [work] under [key], so [running] is true for it meanwhile and
  /// listeners hear when it starts and stops. Answers null, and tells
  /// [onError]'s notice, if it throws an [Exception] and [onError] is given.
  @protected
  Future<R?> run<R>(Object key, Future<R> Function() work,
      {N Function(Exception error)? onError});

  bool running(Object key);

  /// After dispose, notifyListeners and tell do nothing, so async work that
  /// finishes late needs no flag of its own.
  @override
  void dispose();
}

class ViewModelScope<VM extends KViewModel<N>, N> extends StatefulWidget {
  /// Makes the view model, starts it, and disposes it with the scope.
  const ViewModelScope({required VM Function() create, required builder, toast});

  /// A view model made and owned elsewhere, by `main`, a host, or the page
  /// that pushed this one: neither started nor disposed here.
  const ViewModelScope.value({required VM value, required builder, toast});

  final Widget Function(BuildContext context, VM viewModel) builder;

  /// How a notice is shown. Null shows none.
  final KToast Function(BuildContext context, N notice)? toast;
}
```

- **Moving**, one commit per app.
  - `FolderPage`, `HomePage` and `FilesWindowPage` drop their notice
    subscriptions and their `dispose`. `FolderViewModel` becomes a
    `KViewModel<FilesNotice>`.
  - `ConnectViewModel` drops `_pinging` and `_disposed`, and uses
    `run(('ping', id), …)` and `running(('ping', id))`. `DevicesPage`
    owns it with `create`. `PairPage` and `DevicePage`, pushed from it,
    use `.value`. "Try again" still calls `start`.
  - Every page becomes a `ViewModelScope` built from the `builder` and
    the view. A page keeps a `State` only for what really belongs to it,
    such as Files' navigator handling.
  - `main.dart` stops calling `start()`. A scope with `create` starts its
    own view model. One made by `main` or a host is given with `.value`,
    and whoever made it starts it.
- **Tests.** `run` sets and clears `running` and notifies on both,
  `onError` turns an exception into a notice, nothing happens after
  `dispose`, a `create` scope starts and disposes its view model, a
  `value` scope does neither, and notices become toasts. A compile test
  checks that `ViewModelScope(create: () => FolderViewModel(…), …)`
  infers `N` from the view model's type. If Dart does not infer it, the
  scope takes `VM` alone and `toast` takes `Object`.
- **Docs.** The root `CLAUDE.md`'s paragraph on screens, the
  `new-screen` skill (step 2 there becomes "a `ViewModelScope`"), and
  `klaku_app`'s README.

### 4. `KlakuAppSpec`: an app described once

```dart
class KlakuAppSpec<E> {
  const KlakuAppSpec({required this.id, required this.appId,
      required this.title, required this.environment, required this.entries,
      this.uses = const {}, this.commands, this.size, this.density,
      this.seeThrough = false});

  final String id;          // 'files': agents, folders, the launcher
  final String appId;       // 'org.klaku.Files': the runner's and the host's id
  final String title;       // 'Klaku Files'
  final Size? size;         // a new window's size where the app picks it

  /// What the app needs beyond the basics every app gets (step 1's
  /// platform): `Capability.camera`, `Capability.sharedStorage`, ….
  final Set<Capability> uses;

  /// The commands that work whenever the app runs (step 5), from its
  /// environment.
  final List<AppCommand> Function(E environment)? commands;

  /// Makes the app's services for [platform], branching on its kind.
  final Future<E> Function(KlakuPlatform platform) environment;

  /// The app's root for each Dart entry point: 'main', and second ones
  /// such as Files' 'homeMain' or the keyboard's 'keyboardMain'.
  final Map<String, AppRoot Function(AppStart<E> start)> entries;
}

class AppStart<E> {
  final KlakuPlatform platform;
  final E environment;
  final AppWindow window;
}

/// A first screen, or routes with a navigator the app keeps a key to.
class AppRoot {
  const AppRoot.home(Widget home);
  const AppRoot.routes({required RouteFactory onGenerateRoute,
      GlobalKey<NavigatorState>? navigatorKey});
}

Future<void> runKlakuApp<E>(KlakuAppSpec<E> spec,
    {String entry = 'main', KlakuPlatform? platform, KDensity? density});
```

- **What `runKlakuApp` does.** It ensures the binding, gets
  `KlakuPlatform.current(spec.id)` unless given one, makes the
  environment, and runs `KlakuApp(spec: …)` around the entry's root. On
  the web it also turns off the browser's context menu, so right-click
  is the app's own, for every app. `KlakuApp` takes the spec, so `id`
  and `title` are not repeated, and it provides the spec to the tree for
  anything that wants the app's name.
- **Each app** has `lib/<app>.dart` exporting its spec (`filesApp`,
  `calculatorApp`, …), replacing `KlakuFilesApp` and
  `KlakuCalculatorApp`. `main.dart` becomes
  `void main() => runKlakuApp(filesApp);`, and each extra entry point is
  a one-line function with its `@pragma('vm:entry-point')`.
  `main_web.dart` stays where an app has one, since the flake builds it
  by name (`-t lib/main_web.dart`), and becomes one line that passes its
  differences (`density: KDensity.compact`).
- **Access before the app.** `AskForAccess` becomes a gate: it shows its
  child once access is granted, and its asking screen until then. The
  environment factory checks access before the first frame and passes
  the answer in, so a granted app does not flash the asking screen.
  Files' Android entry returns `AppRoot.routes` inside the gate, with
  its navigator key and its listener on `storage.folders` made in the
  environment.
- **The web desktop.** `HostedApp.fromSpec(spec, platform.forApp(...))`
  awaits the spec's environment once, before the app's first window
  opens, and shares it between that app's windows, as one view model is
  shared today. Files' sample home is written by its environment factory
  for `PlatformKind.web`, and it opens at `Desktop` there.
  `apps/desktop/lib/main_web.dart` becomes a list of specs, so adding an
  app to it is one line.
- **One import.** `klaku_app.dart` re-exports `klaku_ui` and
  `klaku_window`. The apps' imports are reduced to it in a separate
  mechanical commit.
- **Capabilities.** `uses` starts with what the apps need today:
  Files' `sharedStorage`, `installedApps` and `wallpaper` on Android;
  Connect's `camera` and `connect`; the keyboard's `textInput`. A memory
  platform made for a spec gives its environment factory only what the
  spec declares, and throws a `StateError` naming the capability when
  the factory reaches for another, so each app's spec test catches an
  undeclared use. A test per Android app checks that its
  `AndroidManifest.xml` asks for exactly the permissions its `uses`
  needs (the camera for Connect, all-files access for Files).
- **Icons** are left out of the spec until the launcher needs them, when
  the design system decides how an app's icon is drawn.
- **Tests.** `runKlakuApp` with a memory platform pumps each entry of
  each app, and each app's screens test starts from its spec. The web
  desktop's test opens every spec in its list.
- **Docs.** The root `CLAUDE.md`'s paragraph on `Environment` (factories
  are given the platform by the spec), each app's `CLAUDE.md` where it
  names `main` or its root widget, and `apps/desktop/CLAUDE.md` on
  hosting.

### 5. Commands

In `klaku_agent`:

```dart
enum CommandEffect { read, change, destroy }

class AppCommand {
  const AppCommand({required this.id, required this.description,
      required this.label, required this.effect, required this.run,
      this.arguments = const [], this.result, this.keys = const [],
      this.enabled});

  final String id;          // 'evaluate': stable, what agents call
  final String description; // for agents: what it does and what it answers
  final String Function(BuildContext context) label; // for people
  final CommandEffect effect;
  final List<CommandArg<Object?>> arguments;
  final ResultShape? result;
  final List<ShortcutActivator> keys;
  final FutureOr<Object?> Function(CommandArgs args) run;
  final bool Function()? enabled;
}

/// An argument: its name, what it means, and its type, which gives both its
/// JSON schema and how its value is read. An optional argument tells an
/// absent value from an explicit null.
class CommandArg<T> {
  const CommandArg.string(String name, String description, {bool optional = false});
  const CommandArg.integer(String name, String description, {bool optional = false});
  const CommandArg.boolean(String name, String description, {bool optional = false});
  const CommandArg.entity(String name, String kind, String description, {bool optional = false});
}

/// A thing commands act on: a file, a device, a tape entry.
class AppEntity {
  const AppEntity({required this.kind, required this.id, required this.name});
}
```

- **Where commands come from.**
  - The app's own: `KlakuAppSpec.commands`, made from its environment.
  - A screen's: `KViewModel.commands`, installed by its
    `ViewModelScope` while it is mounted.
  - Every settings key (step 2): `settings.<key>` reads it and
    `settings.<key>.set` changes it, made by `Prefs` from its keys. A
    boolean key's command is a toggle, and menus show its state.

  A scope installs its commands' `keys` through `Shortcuts` and
  `Actions`, replacing the `CallbackShortcuts` in `CalculatorView` and
  `FilesWindowPage`, and enters them in `klaku_agent`'s registry, scoped
  by window, with inner scopes first.
- **Entities on screen.** A view gives each row that shows an entity the
  semantics identifier `<kind>:<id>` (`file:Notes.txt`,
  `device:3fa…`), so `klaku tree` shows what an agent can pass to a
  command that takes that kind.
- **Confirmation.** A `destroy` command, called by an agent, shows the
  person a confirmation in the app (a `KDialog` naming the command and
  its arguments) and runs only when they agree. Called by the person
  from a menu or a key, it confirms as the app already does for that
  action, or not at all.
- **For agents.** The agent socket answers `{"op": "commands"}` with
  each command's id, description, argument and result schemas, effect
  and whether it is enabled, and `{"op": "do", "command": …, "args":
  {…}}` with what `run` returns, as JSON, or an error saying what was
  wrong with the arguments, for the agent to correct. `klaku commands`
  and `klaku do` on the command line. `klaku mcp` serves one tool per
  command, named `<app>.<command>`, with its `inputSchema`,
  `outputSchema` and hints (`readOnlyHint` for `read`, `destructiveHint`
  for `destroy`), declares `tools.listChanged`, and sends
  `notifications/tools/list_changed` as apps start and stop. A failed
  call answers `isError: true` with the reason. This is the item
  "Commands" in `packages/klaku_agent/todo.md`, which points here.
- **First commands.**
  - Calculator: `evaluate(sum)` answering the result, `tape()`,
    `clear()`.
  - Files: `open(file)`, `go(path)`, `search(query)`, `newFolder(name)`,
    `trash(file)` (a `destroy`). On a phone also `launch(app)` and
    `pin(app)`.
  - Keyboard: `learn(word)`, `forget(word)`, and `autocorrect` as a
    settings key.
  - Connect: `devices()`, `ping(device)`, `invite()`, `forget(device)`
    (a `destroy`).
  - Desktop: `windows()`, `focus(window)`, `close(window)`.
- **Tests.** `klaku_agent/testing.dart` gets
  `testCommands(List<AppCommand> commands, {'evaluate': {'sum': '1+2'}, …})`,
  which calls each command once, checks each result against its
  declared shape, and fails if a command has no entry. Each app's
  `agent_test.dart` uses it with its view models' and spec's commands,
  and `klaku_agent`'s `apps_test.dart` checks that every app calls it.
  `klaku_agent`'s own tests cover argument parsing and its errors, the
  socket and MCP round trips, the hints, `list_changed`, and a
  `destroy` command waiting for confirmation.
- **Later, on the same list:** the command palette that searches inside
  apps, menus built from commands, and calling an app's commands before
  it runs. None is in this plan.
- **Docs.** `klaku_agent`'s README and `CLAUDE.md`, the root
  `CLAUDE.md`'s line on `klaku_agent`, the `new-screen` skill (a screen's
  commands are declared with it, and its rows tagged with their
  entities), and the klaku MCP server's instructions.

### 6. Every string localized

- **`klaku_ui`.** Its strings move to `lib/l10n/klaku_en.arb` and
  `klaku_de.arb`, generated by `flutter gen-l10n` with `format: true`
  into `lib/src/l10n/generated/`. `flutter_localizations` and `intl`
  become dependencies, since the generated code imports them.
  `KLocalizations` stays as a thin hand-written class over the generated
  one, keeping `KLocalizations.of` with its English fallback,
  `delegate`, `supportedLocales`, and `ago(KAgo)`, whose cases become
  ICU plural messages. The apps don't change in this commit.
- **Each app** gets `l10n.yaml`, `lib/l10n/<app>_en.arb` and
  `<app>_de.arb`, and a generated `<App>Strings` class. The spec
  carries the app's delegate, so `KlakuApp` provides it. Every string in
  a view or page moves into the ARB file, with German written in the
  same commit.
- **Generated output and the checks.** The analyzer and the pre-commit
  hook skip `*.g.dart` only. The `generated/` folders are added to the
  analyzer's `exclude` and to the hook's exclusions in the first
  commit, and the docs say so.
- **Sealed notices, not sentences.**
  - Files' `FilesNotice(message)` becomes `Ejected(name)`,
    `EjectFailed(name, detail)`, `Trashed(count, undo)` and so on, and
    the page's `toast` maps each one to text.
  - Connect's ping becomes `Ping(roundTrip, direct)` in `DeviceRow`, and
    the view writes the sentence. `ConnectEnvironment.notRunning`
    becomes a value saying how the service is run (started by the app,
    or a daemon), and the view writes what to do. Its notices, strings
    today, become `ForgetFailed(name, detail)` and the rest. The
    `Scanner`'s `onError`, which hands up a sentence, hands up why the
    camera can't be used instead.
  - An exception's own message, such as `OpenFailure.message`, is shown
    as data inside a localized sentence (`Could not open {name}:
    {detail}`).
- **Tests.**
  - A test per package that runs `flutter gen-l10n` and expects no
    change in the generated files.
  - A test that reads the generator's `untranslated-messages-file` and
    fails if it lists anything, since the generator only writes it.
  - Goldens of one screen per app in German, so a long German word that
    overflows shows up.
- **Docs.** `klaku_ui`'s README on strings, the `new-screen` skill (a
  view's words go in the ARB file), and `.claude/rules/generated.md`
  where it lists generated files.

### 7. Typed platform channels

- **Each channel becomes a Pigeon definition** in the app's
  `pigeons/<name>.dart`, generated into
  `lib/src/data/services/<name>.g.dart` and the app's Kotlin. One commit
  per channel:
  - Files: `android`, `folders`, `apps` with its changes, `home`, and
    `wallpaper` with its changes.
  - Keyboard: `setup` and `input`.
  - Connect: `service`.
- **Directions.** Calls from Dart to Kotlin are `@HostApi`. Streams are
  `@EventChannelApi`, which Pigeon generates for Kotlin. Calls from
  Kotlin into Dart are `@FlutterApi`: Files' `home` and `folders`, the
  keyboard's `setup` changes, and `input`'s `start` and `cursor`. A
  `FlutterApi` call made before Dart has set up its handler fails, so
  the keyboard's `ready` handshake stays: Kotlin waits for it before
  calling into Dart.
- **Engines.** Each engine that runs a second entry point
  (`HomeActivity`, `KeyboardService`) calls the generated `setUp` on its
  own messenger, as it registers channels today.
- **Tests.** A test per app that regenerates and expects no change. The
  apps' existing channel tests (such as `AndroidKeyboardSetup`'s) move to
  the generated APIs.
- **Docs.** Each app's `CLAUDE.md` names its Pigeon files and how to
  regenerate them.

### 8. The rules, enforced

`testAppRules` lives in `klaku_ui/testing.dart`, beside the rules it
already checks, and gains each rule below in the step that makes it
pass:

- **From step 4: no platform checks outside services and views.**
  `defaultTargetPlatform`, `kIsWeb` and `Platform.` don't appear in
  `main*.dart`, pages, view models, repositories or domain code.
- **From step 6: no words in UI code.** A string literal passed as
  `Text(…)`, `label:`, `title:`, `message:`, `placeholder:` or
  `semanticLabel:` under `lib/src/ui/` fails unless the line has a
  `// klaku:` reason, as hard-coded looks do now. Semantic identifiers
  (`#search`) are not words and are not checked.
- **From step 7: no channels by hand.** `MethodChannel(` and
  `EventChannel(` appear only in generated files.

The `platformFree` list each app passes stays as it is.

### 9. `new-app`: a generator and a skill

- **`tool/new_app.dart`**, using only `dart:io`, so it runs without
  resolving the workspace:
  `dart tool/new_app.dart <id> "<Title>" [--android] [--web]`. It
  writes:
  - `apps/<id>/`, with its pubspec, a spec, `main.dart`, `views.dart`,
    an environment factory, a first screen split as `new-screen` splits
    one (with one `Prefs` setting and one command), and both ARB files;
  - its tests: `flutter_test_config.dart`, `layering_test.dart`,
    `screens_test.dart` and `agent_test.dart`;
  - its `CLAUDE.md` and `todo.md`, from templates;
  - runners, from `flutter create --org org.klaku --platforms …`, with
    `MainActivity` replaced by Klaku's;
  - a Widgetbook story and its paths in `widgetbook_test.dart`;
  - and the app in the structured lists: the root `pubspec.yaml`'s
    workspace and `cog.toml`'s scopes and packages.
- **Its test.** `packages/klaku_app/test/new_app_test.dart` runs the
  generator in a temporary `git worktree`. A fast test checks the files
  written. A test tagged `slow` runs `flutter analyze` and the new app's
  tests with goldens skipped, since writing goldens and then comparing
  them proves nothing.
- **The skill**, `.claude/skills/new-app`, runs the generator, then
  writes the app's lines in the root `CLAUDE.md` and `README.md`, runs
  the `golden-review` skill over its first goldens, and lists what is
  left to a person: the icon and the Android signing.
- It comes last because it writes the shape the other steps settle.

### 10. The SDK catalog

`klaku_app`'s README gets a table with one row per service in
`KlakuPlatform`, and one column per platform saying what each does there
or "none yet". It has a section per kit piece (`KViewModel`,
`ViewModelScope`, `Prefs`, `AppCommand`, `KlakuAppSpec`) with a short
example. The table has a column for the apps that use each capability,
read from the specs' `uses`. The root `CLAUDE.md` points at it next to `klaku_ui`'s "The
look". This is the page an agent reads before writing a helper, and it
makes `.claude/rules/shared-code.md` something it can check.

## Order

Steps 1 to 5 are in order, because each one builds on the one before.
Steps 6 and 7 can run alongside, one app at a time, after step 4 (step 6
needs the spec to carry the app's delegate). Step 8's rules arrive with
their steps. Step 9 comes after step 6, and step 10 is written as each
piece lands and finished last.

## Open questions

- **Settings shown inside the app or in a Klaku settings app.**
  `KlakuSettings` is shared by every app but has no screen of its own.
  Once `Prefs` exists, a settings app or a section in each app would
  both be cheap. Decide before a second shared setting is added.
- **Commands across windows on the desktop.** The registry is scoped by
  window. Whether the desktop shell also lists hosted apps' commands as
  its own, for one `klaku do` on the web desktop, is decided in step 5
  with the web desktop in hand.
- **Learned words as data.** The keyboard's `words.json` is data, not
  configuration, but it stays in `config`, since there is no data folder
  yet and a second move costs more than the split is worth. It moves
  when a backup or sync feature needs the split.
