# Todo

What is next, in the plan's order (`plan.md`, M3 on).

- **Text into the shell.** Keys reach it, but a text field in it (the
  launcher's search) needs `flutter/textinput` served by the compositor.
- **A window switcher to see.** Alt+Tab goes down the stack, a window a
  Tab, with nothing drawn; holding Alt could show where it is going.
- **Snapping by dragging** to an edge, as Super and the arrows do now.
- **A maximized or held window dragged** out of it, rather than held still.
- **The cursor on a session of its own** is the compositor's to draw; nested,
  the host draws it.
- **`nix run .#desktop`**: `klaku-desktop-run` as a flake app, for those
  who have not entered the shell.
- **`flake.nix` split into `nix/`**, and `buildFlutterApplication` over the
  workspace's one lockfile, for the packages.
- **The panel's design** is a first pass: windows by title and the time,
  on the design system's parts; it is to be shown and chosen, like the
  home's.
