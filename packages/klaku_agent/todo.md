# Todo

- **Opened by the user, in the app.** `KLAKU_AGENT=1` is for trying it.
  A setting in each app (off unless turned on), and the app showing while
  an agent is connected, in its header. Notes are private text, so the
  setting matters most there.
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
