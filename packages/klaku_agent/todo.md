# Todo

- **Opened by the user, in the app.** `KLAKU_AGENT=1` is for trying it.
  A setting in each app (off unless turned on), and the app showing while
  an agent is connected, in its header. Notes are private text, so the
  setting matters most there.
- **Intents: what an app does, not where to press.** The tree is for
  reading; acting by it breaks as the app is laid out again. `KlakuApp`
  takes the app's intents too, each a name, a description, the JSON schema
  of its arguments and a call into the view model: the Calculator's
  `evaluate(sum)`, `tape()`, `clear()`; Notes' `create(text, color?)`,
  `open(title)`, `list()`, `close(title)`; the Launcher's `launch(app)`,
  `pin(app)`, `unpin(app)`. The socket answers `{"op": "intents"}` and
  `{"op": "do", "intent": …, "args": {…}}`; `klaku intents | do`, and in
  `klaku mcp` two tools, `klaku_intents` and `klaku_do`, not a tool an
  intent: the apps running change, and most clients read the tools once.
  Each app's `agent_test.dart` does each of its intents once. The palette
  that searches inside apps reads the same list. Notes' wait for the
  setting above.
- **The MCP server for everyone.** `.mcp.json` runs `klaku mcp` from the
  flake's shell, for work here; packaging installs `klaku` beside the apps,
  for an agent anywhere on the desktop.
- **Names in Notes and the Launcher.** Both listen and pass
  `expectAgentReady`, but name nothing yet: `note.text`, `note.close`,
  `tile.<app>`, `apps.search`, where an agent would want to find them.
- **Notes' windows by an agent.** Each note is a window in the tree; try
  it live, a note opened, written and closed through `klaku`.
- **Android**: no socket there; TalkBack's tree is the same one, for
  whatever reads it.
