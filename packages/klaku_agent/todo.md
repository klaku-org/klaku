# Todo

- **Opened by the user, in the app.** `KLAKU_AGENT=1` is for trying it.
  A setting in each app (off unless turned on), and the app showing while
  an agent is connected, in its header.
- **The MCP server for everyone.** `.mcp.json` runs `klaku mcp` from the
  flake's shell, for work here; packaging installs `klaku` beside the apps,
  for an agent anywhere on the desktop.
- **Notes and the Launcher listening.** Notes has many windows, each a
  window in the tree; name its controls (`note.title`, `note.text`). Notes
  are private text, so the setting matters most there.
- **A test in `klaku_ui`** that every control a finger can press has a
  label a screen reader says, as the import rule is held.
- **Android**: no socket there; TalkBack's tree is the same one, for
  whatever reads it.
