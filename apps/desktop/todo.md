# Todo

What is next, toward using the desktop day to day (`plan.md`, "Using it
day to day"), then the rest of M3 and M4.

## To use it at all

- **Scaling.** Clients draw at scale 1 and the shell shrinks them to the
  output's 1.33: text small and soft. Tell clients the output's scale
  (`wl_output.scale`, fractional-scale-v1, viewporter) and draw their
  buffers at their own size.
- **A launcher**, over the installed apps' desktop entries; it needs text
  into the shell (below) for its search.
- **Text into the shell.** Keys reach it, but a text field in it needs
  `flutter/textinput` served by the compositor.
- **The clipboard and drag and drop between programs**: Smithay's data
  device is served but never tried; try it, foot to gedit and back.
- **xdg-activation**: one program bringing another's window up.
- **Xwayland**, through xwayland-satellite, for programs that speak X11
  alone.
- **The DRM backend**, run from a second VT, then the NixOS module in a
  boot entry of its own (M5).

## Cost

Measured 2026-12-18, debug build, this machine: the desktop alone 171 MB
(PSS), 185 MB with foot and gedit, and 37 MB of GPU memory; GNOME Shell
here 170 MB. Of the 171, 29 MB is the debug kernel and most of the 55 MB
Dart heap is the JIT's.

- **No CPU copy of a program's pixels.** An shm buffer is copied, then
  uploaded: two copies a window, about 33 MB each for a maximized 4K one.
  Upload from the client's buffer, swizzling on the GPU.
- **A release engine**, built from source into the cache, and the desktop
  measured again in it.
- **Memory tracked** in the NixOS test of the session, with a fixed set of
  windows open.
- **Direct scanout** for a fullscreen window, past Flutter, for games and
  video.

## The window manager and the shell

- **A window switcher to see.** Alt+Tab goes down the stack, a window a
  Tab, with nothing drawn; holding Alt could show where it is going.
- **Snapping by dragging** to an edge, as Super and the arrows do now.
- **A maximized or held window dragged** out of it, rather than held still.
- **A window's own size limits.** `xdg_toplevel.set_min_size` and
  `set_max_size` land in Smithay's `SurfaceCachedState` and never reach a
  handler, so the shell lets a window be resized past them. Read them at
  commit and send them with the window list, for the grips to respect.
- **The cursor on a session of its own** is the compositor's to draw; nested,
  the host draws it.
- **The panel's design** is a first pass: windows by title and the time,
  on the design system's parts; it is to be shown and chosen, like the
  home's.

## On the web

The desktop in a page (`main_web.dart`) hosts Files and Calculator, at
web.klaku.org.

- **A way to open an app** once its window is closed; the launcher above,
  on the web too.
- **The page's title** is the last hosted app's: each app's `WidgetsApp`
  sets it. The desktop's should win.
- **Placement.** A new window opens where `Desk` puts it, over the last.
- **A link from klaku.org** to it, once it is to be shown.
- **Keeping work** in the browser's storage: the platform's file system
  loaded from IndexedDB or OPFS when the page opens and written back as it
  changes, which config and settings live on too, with
  `navigator.storage.persist()` asked for so the browser keeps it. The
  demos on klaku.org stay in memory.
- **Files in and out**: uploading, downloading, and files dropped onto
  Files from the system.
- **Installing it**: a manifest and a service worker, so it opens in a
  window of its own and works offline; it is built with
  `--pwa-strategy=none` until then.

## Nix

- **`nix run .#desktop`**: `klaku dev desktop` as a flake app, for those
  who have not entered the shell.
- **`flake.nix` split into `nix/`**, and `buildFlutterApplication` over the
  workspace's one lockfile, for the packages.
