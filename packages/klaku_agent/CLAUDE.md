# klaku_agent

Every app **open to agents**. `KlakuApp`'s
required `id` (`calculator`) calls `KlakuAgent.listen`, which serves the
app's semantics tree, what a screen reader reads, over a socket in
`$XDG_RUNTIME_DIR/klaku/agent`, when `KLAKU_AGENT=1` is set (never under
`flutter test`); `SemanticsTree` reads it and does actions on it by a
node's `semanticIdentifier`, id or label. `klaku apps | tree <app> | act
<app> <node> <action> [text]` (`bin/klaku.dart`, plain Dart, in the
flake's shell) is the agent's side, and `klaku mcp` the same as an MCP
server, which `.mcp.json` declares. Each app's `test/agent_test.dart`
runs `expectAgentReady` (`testing.dart`: nothing to press unlabelled, no
field that cannot be focused, no name twice) over each of its screens,
and `klaku_agent`'s `apps_test.dart` fails an app without one. Open work
in `packages/klaku_agent/todo.md`.
