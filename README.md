# Klaku

A family of small apps, written in Flutter, that look and work as one:
No accounts, local files, open source.

| | |
|---|---|
| [`apps/calculator`](apps/calculator) | **Calculator**: a sum typed or tapped, worked out exactly, kept on a tape |
| [`apps/connect`](apps/connect) | **Connect**: this device and the devices paired with it, which every app reaches |
| [`apps/files`](apps/files) | **Files**: a file manager of tiles, and a phone's home screen |
| [`apps/keyboard`](apps/keyboard) | **Keyboard**: an Android keyboard that suggests, corrects and learns words |
| [`apps/desktop`](apps/desktop) | **Desktop**: the shell of a Linux desktop environment, drawn by Flutter |
| [`compositor`](compositor) | the desktop's Wayland compositor, in Rust, embedding the Flutter engine |
| [`connectd`](connectd) | Klaku Connect's service, in Rust: this device's identity, its paired devices, and connections to them over Iroh |
| [`packages/klaku_ui`](packages/klaku_ui) | the design system every app draws with, and its Widgetbook |
| [`packages/klaku_app`](packages/klaku_app) | `KlakuApp`, every app's root; the files an app keeps |
| [`packages/klaku_window`](packages/klaku_window) | frameless windows, and screens laid out by input and width |
| [`packages/klaku_connect`](packages/klaku_connect) | Klaku Connect's client: paired devices, and streams to apps on them |
| [`packages/klaku_agent`](packages/klaku_agent) | every app open to AI agents through its semantics tree, and the `klaku agent` command and MCP server |
| [`site`](site) | [klaku.org](https://klaku.org) (11ty), the apps' web demos and the API reference |

## Working on it

The flake has everything: Flutter, Rust, the Android SDK, Node.

```sh
nix develop
flutter pub get            # anywhere: one workspace, one lockfile
klaku --help               # the shell's commands: agent, connect, dev
klaku dev run files        # an app on the desktop: files, calculator, connect...
klaku dev desktop          # the desktop, nested in a window, with hot reload
klaku dev web              # the desktop in a browser, at localhost:8090, with hot reload
klaku dev site             # klaku.org at localhost:8080, with the desktop in a browser beside it
flutter analyze            # the whole workspace, from the root
flutter test               # from an app's or package's folder
```

The shell points git at `.githooks`, whose pre-commit checks the format of
the Dart files staged, then analyzes and tests whatever the commit touches
(and lints and tests the compositor, or Klaku Connect's service, when
it is touched).

Each app and package has a README or `CLAUDE.md` with its layout and how
to run it, and a `todo.md` where it has open work.

## License

GPL-3.0; see [`LICENSE`](LICENSE).
