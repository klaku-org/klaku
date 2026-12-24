# Todo

- **Opened by the user, in the app.** `KLAKU_AGENT=1` is for trying it.
  A setting in each app (off unless turned on), and the app showing while
  an agent is connected, in its header.
- **Commands for apps not yet running.** A command can only be called
  while its app runs. The app-wide ones are known from its spec before it
  starts; `klaku agent do` could start the app, then do it.
- **The web desktop's hosted apps' commands.** One registry serves an
  engine, so the hosted apps' commands join the desktop's, by id; decide
  whether they are named by their app, once the web desktop is open to
  agents.
- **A palette and menus from the commands.** The same list, searched
  inside an app, and shown in its menus with each one's keys.
- **The MCP server for everyone.** `.mcp.json` runs `klaku agent mcp` from
  the flake's shell, for work here; packaging installs `klaku-agent` beside the apps,
  for an agent anywhere on the desktop.
