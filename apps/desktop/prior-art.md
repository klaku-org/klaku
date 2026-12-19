# Prior art

Other desktops that are close to what Klaku Desktop aims for, kept to
compare against when deciding how a part should work. Nothing here is a
decision; a decision is written into the code and the README in its own
terms.

## Denial

[denialwm.org](https://denialwm.org)
([source](https://github.com/denialwm/denial), GPL-3.0-or-later, in
public beta, one developer).

- **Architecture.** One process, `deniald`, embeds the Flutter engine
  through its own embedder. Client windows enter the Dart tree as
  external textures (DMA-BUF or SHM). Dart and Rust talk over FlatBuffers
  (`protocol/denial.fbs`), platform channels and a command bridge. The
  shell's Dart is in `dart_shell/` and hot-reloads. It renders with its
  own Vulkan renderer rather than Impeller.
- **Product.** It ships everything a desktop needs: a lock screen,
  notifications, an overview and portals. Stacking, dwindle tiling and
  scrolling columns can be switched while it runs. Denial Mobile is a
  touch shell, and a phone docked to a monitor runs the desktop. Droidloom
  runs Android apps as Wayland windows.
- **Look.** Glass, blur, rounded corners and accents taken from the
  wallpaper, which is the opposite of Klaku's flat, square look.

## Olo

[olo-desktop.com](https://olo-desktop.com)
([source](https://github.com/benmyles/olo), MIT, in beta, formerly
Tabula).

- **Shape.** A Smithay window server and 24 native apps (files, calendar,
  to-do, editor, calculator, terminal, passwords, a Telegram client and
  more), all in Rust on one kit, drawn with a fork of Zed's GPUI. It runs
  on Fedora only and installs beside GNOME without changing it. Of the
  two, it is closer to Klaku's shape: a suite of apps on one kit.
- **Ideas.** Every window's UI tree can be read and driven by an AI agent
  from a command line, and an agent can have a desktop of its own. Idle
  apps draw no frames. It has seven tiling layouts, with apps laid out for
  half, third and quarter widths, and a palette on ⌘Space over apps,
  commands, settings and windows.
- **Look.** Five retro looks (BeOS, Platinum, Amiga, Aqua), yellow BeOS
  tabs, and menus inside windows.
