# klaku_compositor

The Klaku desktop's compositor: a Rust host, on Smithay, that embeds the
Flutter engine and serves Wayland clients. The engine draws the whole
desktop, the shell in `apps/desktop`, and each client's window is a
texture in it. Window management, frames and the panel are the shell's;
the display, input and the protocols are here.

## Running

From the flake's shell (`nix develop`), which holds the engine pinned to
its Flutter (`nix/flutter-engine.nix`, `KLAKU_FLUTTER_ENGINE`), Rust and the
libraries:

```sh
klaku dev desktop --with foot,test     # nested in a window, hot reload attached
klaku dev desktop --with files --no-attach
```

It builds the shell (`flutter build bundle`) and this crate, starts the
compositor with the shell open to agents (`klaku agent tree desktop`), starts the
clients asked for on its socket, and runs `flutter attach` against the
shell's VM service: `r` hot-reloads the window manager while the clients
stay connected. A Rust change needs the command again. **Ctrl+Alt+Q** quits
(not Escape, which clients need more than we do). The log is
`$XDG_RUNTIME_DIR/klaku/desktop.log`; `RUST_LOG=klaku_compositor=debug`
adds every surface and event to it, and `KLAKU_FRAME_DEBUG=1` the
pipeline's rates, below.

The shell reads `KLAKU_COMPOSITOR=1`, which the compositor sets in the
process they share, to draw the compositor's windows rather than invented
ones. `KLAKU_SHELL_ASSETS` and `KLAKU_ICU_DATA` override where the shell's
`flutter_assets` and the engine's ICU data are; `KLAKU_ENGINE_ARGS` passes
switches to the engine.

`target/debug/test_client` is a client with no toolkit (`--popup` opens a
menu). GTK apps are fussier, and `klaku dev desktop` starts them as they
need:

- **GApplication single-instance handoff.** If an instance is already
  running on the host desktop, a new process registers on the session bus,
  hands the request over, and exits: the window opens over there. Denying
  it a bus is the lightest fix.
- **Portals.** A bus of their own activates xdg-desktop-portal, whose
  backend may expect protocols this compositor does not serve. So:
  `DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent GTK_USE_PORTAL=0
  GIO_USE_VFS=local GDK_BACKEND=wayland`.

A client may also ignore the size it is configured to, which is normal xdg
behaviour rather than a failed resize.

## The engine

`libflutter_engine.so` and `flutter_embedder.h` come from
`nix/flutter-engine.nix`, at the revision of the flake's Flutter
(`flutter.engineVersion`). The revision must match exactly: a mismatch
does not fail at link time but as a crash inside the engine with no useful
message, so a Flutter update without the engine's hash fails at
evaluation instead. Google publishes this library for debug (JIT) builds
alone; a release, AOT, build needs an engine built from source.

## How it fits together

```
                    wayland thread                  raster thread
client ──commit──► ServerState ──► Registry ──► TextureManager ──► GL texture
                        │           (mutex)                            │
                        └── EventLoopProxy ──► winit thread            ▼
                                                    │        Flutter composites
                                              register texture,        │
                                              mark frame available,    ▼
                                              push window list ──► the shell
```

The thread split is the load-bearing part. The Wayland thread never touches
GL; the raster thread never touches Wayland objects. They meet only at the
registry mutex. Uploads happen inside the external-texture callback, which
the engine calls with the context already current — the one place GL is
legal. Dart runs on the engine's own UI thread: a stalled shell cannot
stall a client's input or its frames.

The engine calls `make_current` / `present` on **its own raster thread**,
never on the thread that created the context. So `Gl` is created
not-current and deliberately never bound on the main thread; binding it
there makes every engine GL call fail with `EGL_BAD_ACCESS`.

`resource_context` shares objects with the render context and is bound
surfacelessly on a second thread for texture uploads; the dmabuf import
path uploads from it.

## The shell's API

The shell calls the compositor directly: `src/api.rs` defines, in Rust,
the types and functions between them, and `flutter_rust_bridge_codegen`
generates both sides of the bridge from it, `src/frb_generated.rs` and
the shell's `apps/desktop/lib/src/rust/`, which `CompositorSource` uses.
Both are checked against one definition when they compile, and at start
the shell checks that the two were generated together. The traffic is a
window list and rectangles, never pixels.

- `windows`, a stream out: every window, popup and subsurface, with its
  buffer size, its window geometry within the buffer, and whether we
  decorate it. A stream opened late, as after a hot restart, is sent the
  last list first.
- `move_requests` and `resize_requests`, streams out: a client asking to
  be moved, or resized from an edge.
- `show_content`, in: where the shell drew each client's content, bottom
  to top, in physical pixels, and which window has the keyboard.
- `close`, `resize` and `maximize`, in.

The shell runs in this process, so it finds the bridge with `dlsym` on the
process itself, not in a library. That only sees an executable's dynamic
symbols, so `build.rs` exports the bridge's entry points (`frb_*`, and
`store_dart_post_cobject`) and nothing else. The calls run on Dart's
thread, and reach the rest of the compositor through `src/bridge.rs`: a
mutex for the layout, a channel to the Wayland thread for requests. The
streams are fed from the winit and Wayland threads, since a sink can be
added to from any thread.

After changing `src/api.rs`, run `flutter_rust_bridge_codegen generate`
here (it reads `flutter_rust_bridge.yaml`, and runs `cargo expand`, which
is why the compositor is a library that `main.rs` runs). The generated
files are checked in so the shell builds without the codegen, and the
pre-commit hook generates them again when `src/api.rs` is staged, failing
if they were stale. The codegen and the crate are pinned to the same
version, as is the Dart package.

Flutter's own channels (`flutter/keyevent`, `flutter/mousecursor`,
`flutter/textinput`) stay platform messages: they are the engine's
protocol, not ours.

## Input

```
winit thread                             wayland thread
  pointer/key ──► Router::hit test ──────► ClientInput ──► wl_seat ──► client
       │            (layout rects)          (calloop
       └──► shell (always, for chrome)       channel)
```

Hit testing uses rectangles the *shell* publishes, because only the shell
knows where its own chrome put things. A point in a rectangle is mapped
into the client's window geometry and offset by it: scaled into the whole
buffer instead, every press on a client that draws a shadow round its
window lands a shadow's width off, which a drag on its header survives and
a click on a button does not. Publishing them, rather than asking
Dart to route each event, keeps input off the Dart thread entirely.

Pointer events go to the shell as well as the client. That is deliberate:
the shell needs hover for its chrome, a press on a client's content should
put its window in use, which is the shell's decision, and a window being
moved follows the pointer wherever it is.

`src/input.rs` holds the routing logic and depends on neither GL nor
Wayland, so it is unit-tested directly.

## Keys

A key goes to the client with the keyboard, the shell, or both
(`Router::key`): the shell hears every modifier, whoever has the keyboard,
so it always knows what is held; it has, alone, whatever is pressed with
Super held, Alt+Tab, and every key while no window is in use. A key goes up
where it went down. The shell is sent Flutter's key events
(`FlutterEngineSendKeyEvent`), with the physical and logical ids from
`src/keys.rs`, by evdev code, a table `build.rs` makes from the key data
in the flake's Flutter SDK; each is
followed by the raw message on `flutter/keyevent` a toolkit's embedder
sends, without which the framework holds the event and never hands it on.
Text input into the shell (`flutter/textinput`) is not served yet.

## The cursor

A client's cursor shows over its content and the shell's everywhere else
(`src/cursor.rs`). A client names one (cursor-shape-v1) or draws one on a
surface, copied as it commits; the shell's comes over `flutter/mousecursor`,
the resize arrows over a window's grips, which lie in a band outside it so
they are the shell's alone. Nested, the host draws it; on a session of its
own the compositor will have to.

## Requests, and who decides

Input and requests run in opposite directions and have opposite authority.
Input is *resolved*: the compositor decides which client an event belongs
to and delivers it. A request is only ever a *request*: `close` may produce
a save-changes dialog instead of an exit, and a configure is a suggestion
the client acknowledges when it is ready. Nothing in `wayland/requests.rs`
updates shell state — the change arrives later as a commit, or never.

Sizes cross this boundary in **physical** pixels, because that is what a
client renders into. The shell divides by the device pixel ratio to lay
out, and multiplies again when asking for a resize. Getting this wrong is
not a crash: it is a client rendering at 1x and being upscaled, which just
looks slightly soft.

Minimize is deliberately *not* a request. xdg-shell has no way for a
compositor to minimize a client, because minimized means "not shown" —
which is the shell's business and no concern of the client's.

## Platform tasks

`FlutterProjectArgs.platform_message_callback` fires on *the thread that
called `FlutterEngineRun`* — the winit thread, which is parked in the event
loop. With no custom task runner the engine queues platform messages there
and the embedder never hears from Dart at all, with no error anywhere.
`src/tasks.rs` supplies the platform task runner that makes Flutter's own
channels work.

## Buffers

A `wl_shm` buffer is read from its offset in the client's pool, not from
the pool's start: a client that keeps several buffers in one pool (foot
does) would otherwise be read from memory nothing has drawn in, and show
as an empty window. Its pixels are swizzled to RGBA on the CPU, and an
XRGB buffer's fourth byte, which is padding, is read as opaque.

Every buffer, shm or dmabuf, is **held** from its commit until a newer one
replaces it, the surface takes it away (attaches none) or is destroyed,
and only then released (`ServerState::held`). Released at once, as soon
as it is copied, a toolkit that keeps its buffers' state finds one handed
back that it still counts as ours: GTK 3 warns
(`buffer_release_callback: runtime check failed`) and later fails an
assertion in cairo and exits.

## Subsurfaces

A part of a window on a surface of its own: GTK 3's popovers (its menus),
a video. Each is registered at its first commit once its parent is known
(a window, a popup or another subsurface), has a texture of its own, and
goes to the shell in its window list (`api::windows`) with its offset from its parent's
*surface* (the whole buffer, shadow and all, not the window geometry).
The shell draws it just above its own window, under any window above that
one, and shows its rectangle with the rest, so a click on a menu item goes
to the menu's surface. One that attaches no buffer is hidden; GTK hides a
popover so.

## Pointer input from a socket

`klaku dev desktop` sets `KLAKU_INPUT_SOCKET`, and the compositor takes
pointer input on it (`src/synthetic.rs`): a line each, `move 400 300`,
`down`, `up right`, in the window's physical pixels. The events go the way
winit's do, through the router, so a test or an agent can drag a window,
click a client's button or open a menu without a hand on the mouse.
`key <name> down|up` (`key MetaLeft down`) types, by the names in
`src/keys.rs`. `socat - UNIX-CONNECT:$XDG_RUNTIME_DIR/klaku/input` takes
them by hand.

## Frame pacing

A Wayland client is paced by `wl_surface.frame`: it asks to be told when the
compositor wants another frame, and draws when told. A client that instead
commits in a loop and blocks on "any event" is at the mercy of whichever
events happen to arrive.

Klaku hides that mistake, because it copies shm buffers out on commit and
releases them immediately — a release event per commit, which keeps such a
client running. Real compositors hold the buffer, so the same client only
advances when something else wakes it, which in practice means when the
pointer moves. `test_client` had exactly this bug; it now requests frame
callbacks like a real client.

`KLAKU_FRAME_DEBUG=1` prints the pipeline's per-second rates and is the fastest
way to find which stage stopped:

    [frames/s] commits=55 syncs=55 present=55 texcb=110

Our own presents run at swap interval 0. At the default of 1, `eglSwapBuffers`
blocks until the host compositor's next frame callback, and a host that stops
sending them — because the Klaku window is occluded — parks the engine's raster
thread indefinitely. Pacing is the engine's job; ours is to return promptly.

## Popups

Menus, tooltips and combo box lists arrive as `xdg_popup` surfaces. They are
composited exactly like windows — a buffer with a texture id and a crop, since
GTK draws a shadow into a menu the same way it does into a toplevel — but they
are kept in a separate list all the way to Dart. A popup has no title and no
chrome, and mixing them into the window list would put menus in the panel.

Placement is split the same way everything else is. The client's positioner
resolves anchor, gravity and offset into a rectangle **relative to the parent's
window geometry**; the compositor forwards that offset, and the shell turns it
into a screen position, because only the shell knows where it painted the
parent. A popup parented to another popup is a submenu, so the shell resolves
the chain — which is why the compositor sends popups parents-first.

Dismissal is deliberately not a Wayland grab. A press is routed to whichever
surface it landed on, and popups above that one in creation order are sent
`popup_done`, deepest first. That covers what a grab is observably for at the
cost of implicit pointer capture: press-then-press selects a menu item,
press-drag-release does not.

`./target/debug/test_client --popup` opens one without a toolkit.

## Decorations

Clients either draw their own title bar or accept ours, and drawing both is
the visible failure. `xdg-decoration` is how that gets negotiated: we ask for
server-side, and report what was agreed to the shell as `serverDecorated`, so
it can leave its title bar off.

GTK never binds the protocol at all — it is unconditionally client-side — so
the default for a client that never negotiates has to be "it decorates
itself". Anything else stacks two title bars on every GTK app.

Self-decorating clients also draw their **drop shadow inside the buffer** and
use `set_window_geometry` to mark the real window. gedit commits an 870x570
buffer whose window is `(35, 32, 800, 500)`. Framing the buffer instead of
that rectangle puts a transparent moat around every GTK window, so the crop
is reported to the shell and applied when drawing the texture.

Such a client also cannot move itself: only the shell knows where windows
are. Dragging a GTK headerbar sends `xdg_toplevel.move`, which is forwarded
to the shell on `api::move_requests` for it to carry out.

## dmabuf

The global is version 4 with feedback, not plain v3. v3 advertises formats but
never says *which* GPU to allocate on, so Mesa cannot pick a device and clients
fall back to shm with `failed to get driver name for fd -1` — which looks like
a client bug and is not. The feedback's main device is the whole difference.

Only implicit modifiers (`Modifier::Invalid`) are advertised, letting the
driver choose tiling. Explicit modifier negotiation comes with multi-GPU.

