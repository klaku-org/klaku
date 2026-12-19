# Klaku Desktop: the MVP

A Wayland compositor whose windows Flutter draws. The Rust host
(`compositor/`) owns the display, input and the Wayland protocols; the
Flutter engine, embedded in it, draws the whole desktop as one view, each
client window a texture in it. Window management, frames, the panel and
the launcher are Dart, here, on `klaku_ui` and `klaku_window`, and
hot-reload while clients stay connected.

The MVP is reached when a person can spend an hour in it: a browser, a
terminal and the Klaku apps, windows moved, resized and switched, text
copied between them, at scale 1 and 2. And when anyone on Nix can try it
with one command, and anyone on NixOS can install it with three lines.

## Decisions

Each with its reason; changing one is a decision too, recorded here.

- **Rust on Smithay for the host.** DRM/KMS, libinput, seat handling and
  the protocols are large and not where Klaku differs; Smithay is memory
  safe and its winit backend runs the compositor as a window, which the
  whole dev loop rests on.
- **The Flutter embedder API**, `libflutter_engine.so`, pinned by the
  flake to its Flutter's engine revision (`nix/flutter-engine.nix`), so
  the shell's kernel always matches the engine that runs it.
- **OpenGL first, Vulkan later.** Client buffers come in as GL external
  textures (dmabuf as an EGLImage, shm uploaded). The embedder's Vulkan
  external textures (Flutter 3.50) are the next step.
- **Dart never stands between a client and its input.** Three threads,
  meeting at mutexes: the Wayland server's, winit's (the window, input,
  the engine's platform tasks) and the engine's own. The shell shows
  where it drew each client's content, and the compositor routes input
  against those rectangles itself, so a stalled shell cannot stall a
  client, and Ctrl+Alt+Q quits whatever Dart is doing.
- **JSON over four platform channels** between the shell and the
  compositor (`compositor/src/channels.rs`, `CompositorSource`): a window
  list and rectangles, never pixels, which travel as textures. Typed FFI
  waits until the channels are measured to cost something.
- **The shell draws frames where a program agrees to it.** The compositor
  asks for server-side decorations (xdg-decoration); a program that never
  answers, as GTK's never do, draws its own, and its window is its window
  geometry, the shadow it draws round it cut off. Klaku's apps keep their
  own `klaku_window` frame.
- **Window management is plain Dart state** (`Desk`): the stack, focus,
  placement, minimized and maximized, unit-tested with no compositor; a
  window being moved or resized is the view model's, which a program's
  own move request joins.
- **The shell runs on its own too**, over invented windows
  (`InventedSource`), for work on its look in a plain window and in the
  Widgetbook.
- **The shell runs in a web page too**, with Klaku's apps as widgets in
  its own tree (`HostedSource`), not as separate Flutter builds in frames:
  one engine and one set of fonts, and one semantics tree for agents. Each
  app draws its own frame, as it does in the compositor, and sees its
  window as its screen.
- **One output.** Several monitors (`FlutterEngineAddView`, a view each)
  come after the MVP.
- **Open to agents.** The shell is a Klaku app: under `KLAKU_AGENT=1` the
  whole desktop, frames, panel and client windows as drawn, is in
  `klaku tree desktop` and `klaku shot desktop`, and every window's
  commands can be pressed by name.

## Layout

```
compositor/          the Rust crate, klaku_compositor
  src/engine.rs      the engine: renderer, task runner, textures, messages
  src/wayland/       the server: xdg-shell, decorations, buffers, input
  src/input.rs       routing input against the shell's rectangles
  src/channels.rs    what crosses to the shell, both ways
  src/bin/test_client.rs  a client with no toolkit
apps/desktop/        the shell, klaku_desktop
nix/
  flutter-engine.nix the engine at the flake's Flutter's revision
  desktop-run.nix    klaku-desktop-run
flake.nix            the shell (Rust, the engine, the libraries, clients)
```

To come: `compositor/src/backend/` (winit, drm, headless), and in `nix/`
the packages, the NixOS module, the VM, the microVMs and the tests.

## Dev experience

Fastest first. Each finds what the one before it cannot.

### 1. Tests, and the shell on its own

`flutter test` in apps/desktop: the desk, the view model's moves and
resizes, the channels' parsing, and an agent using the desktop by name;
`cargo test` and `cargo clippy` in compositor/. Both in the pre-commit
hook. `flutter run -d linux` in apps/desktop draws the shell over
invented windows, and the Widgetbook has its states.

### 2. Nested: `klaku-desktop-run` (done)

The compositor on its winit backend, a window on the desktop you are in
(nixGL off NixOS). It builds both halves, starts the shell open to agents,
starts the clients asked for (`--with foot,test,notes,calculator,files`)
on its socket, and attaches `flutter attach -d linux` to the shell's VM
service: **`r` hot-reloads the window manager, clients still connected**
(measured: one library, under 200 ms). A Rust change needs the command
again. This is where most work happens. Next: `nix run .#desktop`, the
same from the flake for anyone.

### 3. The real session in a VM: `nix run .#vm`

A NixOS VM built from `nixosModules.klaku-desktop`, booted by QEMU with
virtio-gpu (virgl) into the compositor on its DRM backend through greetd.
It tests what nesting cannot: taking the seat and the VT, modes, libinput,
the session's environment, D-Bus, portals. The repository is shared into
it (virtiofs) and the VM service port forwarded, so `flutter attach` from
the host hot-reloads the shell in the VM's real session. Its disk is
thrown away on exit.

### 4. microVMs: the agent's desk and the matrix

microvm.nix, declared in the flake: boot in seconds, share the host's
`/nix/store`, several at once.

- **The agent's desk.** A Klaku desktop of its own on the compositor's
  headless backend (offscreen GL, llvmpipe: no display needed), its agent
  socket reached from the host over vsock. `klaku` learns that transport
  the way it learned the phone's, so an agent tries a change in a desktop
  that is not yours.
- **The matrix.** The same session under the settings that break things:
  scale 2, a small screen, touch only, a fresh user, a slow CPU.

### 5. Your machine, safely

- **From a second VT first.** Ctrl+Alt+F3, log in, run the session: the
  compositor takes that VT, the desktop you use keeps running on its own,
  and Ctrl+Alt+Q, handled in Rust before the shell sees it, always quits.
- **Then as a session.** `~/git/nixos-config` takes the flake as an input
  and imports the module in a specialisation: a boot entry of its own.
  `nixos-rebuild switch --override-input klaku ~/git/klaku` puts the
  working tree on the machine without a push.

### Tests in `nix flake check`

- Builds: engine, compositor, shell, each app, the module's VM.
- The workspace's tests, `cargo clippy`, `cargo test`, `nixpkgs-fmt`.
- **NixOS tests of the session.** A VM boots into the compositor on DRM
  with software GL, starts clients and asserts over the agent socket, as
  was done by hand here: "foot and the test client are on the desk;
  maximize foot; it fills the desk at the size it drew; close the test
  client; it is gone." Failing runs keep `klaku shot`'s pictures.

CI (GitHub Actions with Nix) runs `nix flake check` on each push and
pushes what it built to a public Cachix cache.

## For others on Nix

- **Try it, nothing installed:** `nix run github:klaku-org/klaku#desktop`
  (nested, on the desktop they already have) or `#vm` (the whole session).
- **Install it on NixOS:**

  ```nix
  inputs.klaku.url = "github:klaku-org/klaku";
  imports = [ inputs.klaku.nixosModules.default ];
  programs.klaku-desktop.enable = true;
  ```

- **No compiling.** `nixConfig.extra-substituters` and the cache's key in
  the flake; Nix asks once to trust them.
- **Work on it:** `nix develop` (or direnv) has Flutter, the pinned engine,
  Rust, the libraries and the test clients; `klaku-desktop-run` is the
  first thing to type. x86_64 and aarch64 Linux.

## Using it day to day

Not yet: the desktop runs nested in another desktop's window alone. The
shortest way to a session that can be used for real, in order:

1. Nested, usable for an hour: scaling, a launcher, the clipboard tried.
2. The DRM backend, from a second VT, the other desktop still running.
3. The NixOS module in a boot entry of its own, still a debug engine.
4. A release engine, which a session for real use wants: no VM service
   open, less memory.

`todo.md` holds each.

## Milestones

Each ends in something seen running and a check that keeps it.

### M0: foundation (done)

The spikes, answered:

1. **The engine.** Google publishes `linux-x64-embedder` and
   `linux-arm64-embedder` for each engine revision, in **debug (JIT)
   alone**; the GTK library's release builds hide the embedder API. The
   revision is `flutter.engineVersion` in nixpkgs. Debug is enough for
   the MVP; a release, AOT, desktop needs the engine built from source,
   once, into the cache.
2. **The renderer.** The embedder's OpenGL backend draws client textures
   (shm and dmabuf) at 3.47.
3. **Task runners.** A platform task runner of our own is needed for the
   channels to work at all; the UI isolate stays on the engine's thread
   (see Decisions).
4. **Hot reload.** `flutter attach -d linux --debug-url` reaches the
   embedded shell's VM service and reloads it.
5. **Flutter 3.50**, for Vulkan external textures, is not yet in the
   flake's nixpkgs; 3.47 does for now.

The engine derivation, Rust and the libraries in the flake's shell,
`klaku-desktop-run`, the compositor and the shell in the pre-commit hook.
Still to do: `flake.nix` split into `nix/`, `buildFlutterApplication` over
the workspace's lockfile, CI and the cache.

### M1: first pixels (done)

The host embeds the engine on winit and the shell draws the desk and the
panel; hot reload through `flutter attach`; the agent socket up.

### M2: one window (done)

xdg-shell toplevels; shm and dmabuf buffers as external textures; input
routed against the shell's rectangles; title bars and caption buttons;
close, maximize and minimize, tried by an agent on foot and the test
client.

### M3: the window manager

Done so far, tried by pointer and key input from the compositor's
socket: moving by the shell's title bar and by a program's own header
(gedit's, Notes'), resizing by the shell's grips (in a band outside the
window) and by a program's own edges, clicks into programs that draw their
own frame, the window in use told so, GTK 3's menus (subsurfaces), menus
chosen by holding the button, buffers held until replaced (without which
gedit crashed), the client's cursor over its content and the shell's
elsewhere, keys to the window in use and the shell's own (Alt+Tab,
Super+arrows: maximize, put away, halves). To do: text into the shell;
xdg-activation; the clipboard and drag and drop; scale 1 and 2
(fractional-scale, viewporter); the first NixOS test.

**Done when** Firefox, foot and Notes are used together and text copies
between them.

### M4: the shell

A launcher over the installed apps' desktop entries; a window switcher;
shortcuts (Super, Alt+Tab, Super+arrows); the accent and scale set in one
place and read by every Klaku app through `KlakuApp`.

**Done when** a session starts, launches and switches apps and ends
without a terminal.

### M5: the real session

The DRM backend: KMS, libinput, libseat through logind, VT switching.
`nixosModules.klaku-desktop` with the session entry, portals, polkit
agent, fonts. `nix run .#vm`; the NixOS tests in the checks; the second
VT on this machine.

**Done when** the VM boots into it and this machine runs it from a VT.

### M6: microVMs and the headless backend

The headless backend; the agent's desk with `klaku` over vsock; the
matrix.

**Done when** an agent opens a window on its desk, reads it and closes
it, from the host, while the desktop here is untouched.

### M7: the MVP

The specialisation on this machine; the hour of real use, and what it
finds fixed; the README's Nix section; packages served from the cache.

**Done when** someone else, on their NixOS machine, installs it from the
three lines above and logs in.

## After the MVP

Xwayland (through xwayland-satellite before anything of our own); several
monitors; the Vulkan path; a release engine built from source;
notifications (`org.freedesktop.Notifications`); the lock screen, which is
security work and gets its own plan; our own portals; the shell's engine
restarted without losing clients; a touch shell; layer-shell for others'
panels; an installable image.

## Risks

- **Every frame through Flutter.** The shell composites every window as a
  texture, a full-screen pass a compositor that draws windows directly
  does not make: a little more latency, GPU work and memory, most felt in
  fullscreen games and video, until a fullscreen window can bypass it.
- **Memory per window.** Each shm window is held twice, as pixels and as a
  texture (see `todo.md`, Cost); the shell's own state is small.

- **Debug engine only.** Until an engine is built from source the desktop
  runs JIT: slower to start, larger, and with a VM service open on
  localhost, which a session for real use must not have.
- **Frame timing** between Wayland's frame callbacks and the engine's
  presentation is where stutter will come from; `KLAKU_FRAME_DEBUG=1`
  counts each stage.
- **Input** is the longest tail: grabs, popups, key repeat, IME, touch.
- **Real clients surprise.** Each so far did: GTK's single-instance
  handoff and portals, shadows drawn into buffers, buffers at an offset in
  their pool. Each new client tried is a test.
- **Engine updates** move the embedder API under us; the engine pinned by
  the flake means an update is one reviewed commit, never drift.
