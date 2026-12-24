# Klaku

A suite of small Flutter apps in one Dart workspace: the root
`pubspec.yaml` lists the apps and packages, which share one lockfile and one
Flutter (the flake's). Apps live in `apps/`, what they share in `packages/`.
`LICENSE` (GPL-3.0) covers the repository. Before each commit,
`.githooks/pre-commit` analyzes and tests what it touches, and
`.githooks/commit-msg` checks the message against `cog.toml` (the flake's
shell sets `core.hooksPath`); `--no-verify` skips both. `flutter pub get`
anywhere in the repository resolves the whole workspace. A tool the shell
lacks (python, jq) is used through `nix shell nixpkgs#<tool>` rather than
worked around. The shell's own commands all go through `klaku`: `klaku
dev` runs the apps and the desktop from the working tree and makes new
apps, `klaku agent` reaches the apps open to agents, and `klaku connect`
is Klaku Connect's service. `klaku <command>` runs `klaku-<command>`.

Each app and package has its own version, from 0.1.0, which `cog bump
--auto` raises from the commits that touched it since its last tag, writing
its `CHANGELOG.md` and the version in its `pubspec.yaml` (or the
compositor's or `connectd`'s `Cargo.toml`) and tagging it (`files-0.2.0`); see `cog.toml`.

How every app looks is in `packages/klaku_ui/README.md`, under "The
look"; read it before changing a screen. What every app is built on (its spec,
the platform's services, view models, settings, commands and the tests
each app runs) is `packages/klaku_app/README.md`; read it before writing a
helper in an app. Everything `klaku_app` exports, its own and what it
re-exports from `klaku_ui`, `klaku_window` and `klaku_agent`, is in the
API reference on klaku.org, grouped by the `{@category …}` at the end of
each public declaration's doc comment; a new one takes one of the
categories in `packages/klaku_app/dartdoc_options.yaml`, or the site's
build fails.

Each app and package has a `CLAUDE.md` of its own, read when working in it:
its layout, its parts, how to run it, where its open work is. Below is only
what each is.

Every app's screens are split the same way. A `<screen>_view.dart` draws
from values alone: a state (`<screen>_state.dart`, where it has many) and
`on…` callbacks, a null one leaving its command out. A `<screen>_page.dart`
is thin: a `ViewModelScope` (`klaku_app`) over the view model, a
`KViewModel`, handing the view its state and callbacks and showing the
view model's notices as toasts; the scope makes, starts and disposes the
view model, or is given it with `.value` by whoever owns it. Each app's `lib/views.dart` exports its views for the
Widgetbook, and its `test/layering_test.dart` fails one that reaches a view
model, a page, `data/` or the platform; the Widgetbook's `apps_test.dart`
fails a view with no story. The steps for a new screen are the
`new-screen` skill. Each app is described once, as a `KlakuAppSpec` in
`lib/<app>.dart` (its id, title, the capabilities it uses, how its
environment is made, and its root for each Dart entry point), which
`main.dart` runs with `runKlakuApp`, a host such as the web desktop builds
with `HostedApp.fromSpec`, and its `test/spec_test.dart` checks with
`testAppSpec`; an app imports `klaku_app`, which re-exports `klaku_ui` and
`klaku_window`. What every app is given by the
platform it runs on (its file system and folders, the system's
appearance, Klaku's settings, its window) is `klaku_app`'s
`KlakuPlatform`, chosen once in `main` by `KlakuPlatform.current`, or
`KlakuPlatform.memory` in tests and web demos. What only one app needs
and differs by platform is that app's `Environment`
(`lib/src/data/services/environment.dart`), made from the platform in
`native_environment.dart`, by its kind; Klaku Desktop's is the
compositor's windows, invented ones, or on the web Klaku's apps hosted
in its own tree, each on the desktop's platform made its own
(`KlakuPlatform.forApp`). The calculator has no services, so it has no
Environment.

- `apps/calculator`: **Klaku Calculator**, a sum typed or tapped, worked out
  exactly and kept on a tape.
- `apps/connect`: **Klaku Connect**, which runs Klaku Connect's service on a
  phone and shows it: the devices paired with this one, and pairing.
- `apps/files`: **Klaku Files**, a file manager of tiles that is also a
  phone's home.
- `apps/keyboard`: **Klaku Keyboard**, an Android keyboard that suggests,
  corrects and learns words, with emoji.
- `apps/desktop`: **Klaku Desktop**, the desktop environment's shell:
  windows, their frames and the panel, drawn by Flutter in the compositor.
- `compositor`: the desktop's **Wayland compositor**, in Rust, embedding
  the Flutter engine that draws the shell; `klaku dev desktop` runs it
  nested, with hot reload.
- `connectd`: **Klaku Connect**'s service, in Rust: one Iroh endpoint per
  device, which every app shares, holding its identity, the devices it
  is paired with and connections to them.
- `packages/klaku_ui`: the **design system** every app draws with, on
  Flutter's widgets layer, and its Widgetbook.
- `packages/klaku_window`: the frame a **frameless window** draws for
  itself, and `AppScreen`, a screen laid out by input and by width.
- `packages/klaku_app`: **`KlakuApp`**, every app's root, in the system's
  accent and Klaku's own settings.
- `packages/klaku_connect`: **Klaku Connect's client**, in plain Dart:
  the devices paired with this one, and streams to apps on them, through
  the service's socket.
- `packages/klaku_agent`: every app **open to agents**, on the desktop or
  a phone: its semantics tree, its windows as drawn and its commands, over
  a socket, and the `klaku agent` command and MCP server that read, see and act
  on it, and do its commands.
- `site`: **klaku.org**, built with 11ty, the apps' web demos and the API
  reference (dartdoc's, for `klaku_app` and `klaku_connect`).

Skills in `.claude/skills`: `new-app` (an app, made by
`klaku dev new-app`), `new-screen` (a screen, or a state of one),
`golden-review` (goldens written again after a change in look, and looked
at), `phone-deploy` (the apps built and put on the phone, its data kept).
