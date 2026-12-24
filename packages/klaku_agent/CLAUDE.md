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

`klaku agent apps | tree <app> | shot <app> [folder] | act <app> <node>
<action> [text] | commands <app> | do <app> <command> [json]`
(`bin/klaku.dart`, plain Dart, `klaku-agent` in the flake's shell) is the
agent's side, and `klaku agent mcp` the same as an MCP server, which `.mcp.json`
declares (`klaku_screenshot` gives the pictures themselves). `--every <ms>
--for <ms>` on `shot` makes a series, for what moves, taken in the app at
its own pace (`Screenshots.series`); on `act`, from the moment of the
action. It finds the phone's apps over `adb` (their sockets in
`/proc/net/unix`), named `files.4242@<serial>`, and reaches each through
a port `adb forward` opens for the one request.

What an app can do, by name, is its commands (`lib/src/commands.dart`):
an `AppCommand` has an id, a description for agents, a label for
people, what it does to the world (`CommandEffect`), typed arguments
(`StringArg`, `IntArg`, `BoolArg`, `EntityArg`, which give its JSON
schema and read what an agent sends), the schema of its answer, and keys.
The things commands act on are `AppEntity`s, whose rows a view tags
`#<kind>:<id>`. `CommandRegistry` holds what is mounted (`klaku_app`'s
`KlakuApp` and `ViewModelScope` add theirs), and the socket's
`{"op": "commands"}` and `{"op": "do", …}` list and do them, asking the
person first where one destroys; `klaku agent commands <app>` and
`klaku agent do <app> <command> [json]` on the command line, and in
`klaku agent mcp` a tool
each, `<app>_<command>`, its hints from its effect, the list sent again
(`notifications/tools/list_changed`) as apps start and stop.

Each app's `test/agent_test.dart` runs `expectAgentReady` (`testing.dart`:
nothing to press unlabelled, no field that cannot be focused, no name
twice) over each of its screens, and `expectCommands` over its commands
(each called once, its answer checked against what it says), and
`klaku_agent`'s `apps_test.dart` fails an app without them. Open work in `todo.md`.
