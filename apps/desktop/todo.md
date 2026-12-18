# Todo

What is next, in the plan's order (`plan.md`, M3 on).

- **Resizing a program that draws its own frame by its own edges.** A
  GTK app's `xdg_toplevel.resize` is dropped (`compositor/src/wayland/
  xdg.rs`); the shell's grips work, but cover its edges.
- **Menus held down.** A popup's grab is not a Wayland grab: press, drag
  to an item and let go does not choose it; click, then click, does.
- **Keys for the shell.** Keys go to the client in use alone; the shell
  hears none until the embedder's key events are sent (HID usage codes),
  which shortcuts and the launcher need. Keys from the input socket too,
  for tests to type.
- **The cursor.** Clients' cursors and the shell's own shapes (resize
  edges) are not shown yet.
- **`nix run .#desktop`**: `klaku-desktop-run` as a flake app, for those
  who have not entered the shell.
- **`flake.nix` split into `nix/`**, and `buildFlutterApplication` over the
  workspace's one lockfile, for the packages.
- **The panel's design** is a first pass: windows by title and the time,
  on the design system's parts; it is to be shown and chosen, like the
  home's.
