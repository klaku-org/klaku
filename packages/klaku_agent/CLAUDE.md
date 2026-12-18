# klaku_agent

Every app **open to agents**. `KlakuApp`'s required `id` (`calculator`)
calls `KlakuAgent.listen`, which serves the app's semantics tree, what a
screen reader reads, and its windows as drawn (`Screenshots`, a PNG
each), over a socket: on the desktop in `$XDG_RUNTIME_DIR/klaku/agent`,
when `KLAKU_AGENT=1` is set; on a phone, a socket with a name and no file,
`klaku-agent.<app>.<pid>`, when `adb shell setprop debug.klaku.agent 1`
was set before the app started (a restart of the phone clears it). Never
under `flutter test`. `SemanticsTree` reads the tree and does actions on
it by a node's `semanticIdentifier`, id or label.

`klaku apps | tree <app> | shot <app> [folder] | act <app> <node> <action>
[text]` (`bin/klaku.dart`, plain Dart, in the flake's shell) is the
agent's side, and `klaku mcp` the same as an MCP server, which `.mcp.json`
declares (`klaku_screenshot` gives the pictures themselves). `--every <ms>
--for <ms>` on `shot` makes a series, for what moves, taken in the app at
its own pace (`Screenshots.series`); on `act`, from the moment of the
action. It finds the phone's apps over `adb` (their sockets in
`/proc/net/unix`), named `notes.4242@<serial>`, and reaches each through
a port `adb forward` opens for the one request. `klaku record <file>.webm
--for <ms>` records the desktop for the user to watch
(`ScreenRecording`, over GNOME Shell's screencast on D-Bus, the one way
under Wayland); a clip on either is the `record-clip` skill.

Each app's `test/agent_test.dart` runs `expectAgentReady` (`testing.dart`:
nothing to press unlabelled, no field that cannot be focused, no name
twice) over each of its screens, and `klaku_agent`'s `apps_test.dart`
fails an app without one. Open work in `todo.md`.
