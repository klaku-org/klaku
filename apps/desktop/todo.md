# Todo

What is next, in the plan's order (`plan.md`, M3 on).

- **Moving and resizing by hand.** The view model's grab is tested, but
  not yet felt in the window: a title bar dragged, every edge and corner,
  and a GTK app's own header dragged (`klaku/gestures`).
- **A real GTK app.** `--with notes` (and gedit) on the desk: its shadow
  cut off by its window geometry, its menus as popups, placed and
  dismissed.
- **Keys for the shell.** Keys go to the client in use alone; the shell
  hears none until the embedder's key events are sent (HID usage codes),
  which shortcuts and the launcher need.
- **The cursor.** Clients' cursors and the shell's own shapes (resize
  edges) are not shown yet.
- **`nix run .#desktop`**: `klaku-desktop-run` as a flake app, for those
  who have not entered the shell.
- **`flake.nix` split into `nix/`**, and `buildFlutterApplication` over the
  workspace's one lockfile, for the packages.
- **The panel's design** is a first pass: windows by title and the time,
  on the design system's parts; it is to be shown and chosen, like the
  home's.
