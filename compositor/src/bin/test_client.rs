//! A minimal Wayland client for testing the klaku compositor.
//!
//! Exists because real toolkits drag in D-Bus, portals, and single-instance
//! handoff, any of which can look like a compositor bug when it is not. This
//! draws an animated gradient into `wl_shm` and nothing else, so if pixels do
//! not appear the fault is ours.
//!
//! Run with `WAYLAND_DISPLAY=wayland-N cargo run --bin test_client`.

use std::os::fd::AsFd;
use std::time::Instant;

use memmap2::MmapMut;
use wayland_client::protocol::{
    wl_buffer, wl_callback, wl_compositor, wl_keyboard, wl_pointer, wl_registry, wl_seat, wl_shm,
    wl_shm_pool, wl_surface,
};
use wayland_client::{delegate_noop, Connection, Dispatch, QueueHandle};
use wayland_protocols::xdg::decoration::zv1::client::{
    zxdg_decoration_manager_v1, zxdg_toplevel_decoration_v1,
};
use wayland_protocols::xdg::shell::client::{
    xdg_popup, xdg_positioner, xdg_surface, xdg_toplevel, xdg_wm_base,
};

/// Fallback size, used until the compositor configures one.
const WIDTH: i32 = 640;
const HEIGHT: i32 = 400;

/// Size of the popup opened by `--popup`.
const POPUP: (i32, i32) = (220, 160);

/// Where the popup's pixels live in the shm pool, past anything the toplevel
/// will ever use at the sizes this client is configured to.
const POPUP_OFFSET: usize = 3840 * 2160 * 4;

struct State {
    compositor: Option<wl_compositor::WlCompositor>,
    shm: Option<wl_shm::WlShm>,
    wm_base: Option<xdg_wm_base::XdgWmBase>,
    seat: Option<wl_seat::WlSeat>,
    /// Bound so the compositor is asked for server-side decorations. A client
    /// that never binds this tells the compositor it draws its own, and the
    /// shell then omits its chrome. That's correct for GTK, but wrong for a
    /// client like this one, which draws nothing but a gradient.
    decoration_manager: Option<zxdg_decoration_manager_v1::ZxdgDecorationManagerV1>,
    configured: bool,
    closed: bool,
    /// Size the compositor last asked for. Honouring this is what makes a
    /// resize request observable: without it the client renders at a fixed
    /// size forever and the texture is merely stretched.
    size: (i32, i32),
    /// Counted so a test run can assert input actually arrived.
    pointer_events: u32,
    key_events: u32,
    /// Set once the compositor has configured the popup, which must happen
    /// before a buffer can be attached.
    popup_configured: bool,
    /// Set when the compositor dismissed the popup, e.g. on a click outside it.
    popup_done: bool,
    /// Set when the compositor is ready for the next frame.
    frame_done: bool,
}

impl Dispatch<wl_registry::WlRegistry, ()> for State {
    fn event(
        state: &mut Self,
        registry: &wl_registry::WlRegistry,
        event: wl_registry::Event,
        _: &(),
        _: &Connection,
        qh: &QueueHandle<State>,
    ) {
        if let wl_registry::Event::Global {
            name, interface, ..
        } = event
        {
            match interface.as_str() {
                "wl_compositor" => {
                    state.compositor =
                        Some(registry.bind::<wl_compositor::WlCompositor, _, _>(name, 4, qh, ()));
                }
                "wl_shm" => {
                    state.shm = Some(registry.bind::<wl_shm::WlShm, _, _>(name, 1, qh, ()));
                }
                "xdg_wm_base" => {
                    state.wm_base =
                        Some(registry.bind::<xdg_wm_base::XdgWmBase, _, _>(name, 1, qh, ()));
                }
                "wl_seat" => {
                    state.seat = Some(registry.bind::<wl_seat::WlSeat, _, _>(name, 5, qh, ()));
                }
                "zxdg_decoration_manager_v1" => {
                    state.decoration_manager = Some(
                        registry.bind::<zxdg_decoration_manager_v1::ZxdgDecorationManagerV1, _, _>(
                            name,
                            1,
                            qh,
                            (),
                        ),
                    );
                }
                _ => {}
            }
        }
    }
}

impl Dispatch<xdg_wm_base::XdgWmBase, ()> for State {
    fn event(
        _: &mut Self,
        wm_base: &xdg_wm_base::XdgWmBase,
        event: xdg_wm_base::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        // Answering ping is mandatory; a compositor may kill clients that do
        // not respond.
        if let xdg_wm_base::Event::Ping { serial } = event {
            wm_base.pong(serial);
        }
    }
}

/// The role is carried in the dispatch data so one impl can serve both the
/// toplevel's xdg_surface and the popup's.
#[derive(Clone, Copy, PartialEq)]
enum Role {
    Toplevel,
    Popup,
}

impl Dispatch<xdg_surface::XdgSurface, Role> for State {
    fn event(
        state: &mut Self,
        xdg_surface: &xdg_surface::XdgSurface,
        event: xdg_surface::Event,
        role: &Role,
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        if let xdg_surface::Event::Configure { serial } = event {
            xdg_surface.ack_configure(serial);
            match role {
                Role::Toplevel => state.configured = true,
                Role::Popup => state.popup_configured = true,
            }
        }
    }
}

/// The compositor answering `wl_surface.frame`: draw the next one now.
impl Dispatch<wl_callback::WlCallback, ()> for State {
    fn event(
        state: &mut Self,
        _: &wl_callback::WlCallback,
        event: wl_callback::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        if let wl_callback::Event::Done { .. } = event {
            state.frame_done = true;
        }
    }
}

impl Dispatch<xdg_popup::XdgPopup, ()> for State {
    fn event(
        state: &mut Self,
        _: &xdg_popup::XdgPopup,
        event: xdg_popup::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        match event {
            xdg_popup::Event::Configure {
                x,
                y,
                width,
                height,
            } => {
                eprintln!("[client] popup configured to {width}x{height} at {x},{y}");
            }
            xdg_popup::Event::PopupDone => {
                eprintln!("[client] popup dismissed by the compositor");
                state.popup_done = true;
            }
            _ => {}
        }
    }
}

impl Dispatch<xdg_toplevel::XdgToplevel, ()> for State {
    fn event(
        state: &mut Self,
        _: &xdg_toplevel::XdgToplevel,
        event: xdg_toplevel::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        match event {
            xdg_toplevel::Event::Close => {
                eprintln!("[client] compositor asked us to close");
                state.closed = true;
            }
            xdg_toplevel::Event::Configure { width, height, .. }
                if width > 0 && height > 0 && state.size != (width, height) =>
            {
                eprintln!("[client] configured to {width}x{height}");
                state.size = (width, height);
            }
            _ => {}
        }
    }
}

impl Dispatch<wl_seat::WlSeat, ()> for State {
    fn event(
        _: &mut Self,
        seat: &wl_seat::WlSeat,
        event: wl_seat::Event,
        _: &(),
        _: &Connection,
        qh: &QueueHandle<State>,
    ) {
        // Capabilities arrive after binding; take whatever the compositor offers.
        if let wl_seat::Event::Capabilities { capabilities } = event {
            eprintln!("[client] seat capabilities: {capabilities:?}");
            seat.get_pointer(qh, ());
            seat.get_keyboard(qh, ());
        }
    }
}

impl Dispatch<wl_pointer::WlPointer, ()> for State {
    fn event(
        state: &mut Self,
        _: &wl_pointer::WlPointer,
        event: wl_pointer::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        match event {
            wl_pointer::Event::Enter {
                surface_x,
                surface_y,
                ..
            } => {
                eprintln!("[client] pointer entered at {surface_x:.0},{surface_y:.0}");
                state.pointer_events += 1;
            }
            wl_pointer::Event::Motion {
                surface_x,
                surface_y,
                ..
            } => {
                state.pointer_events += 1;
                if state.pointer_events.is_multiple_of(20) {
                    eprintln!(
                        "[client] pointer at {surface_x:.0},{surface_y:.0} ({} events)",
                        state.pointer_events
                    );
                }
            }
            wl_pointer::Event::Button {
                button, state: btn, ..
            } => {
                eprintln!("[client] button {button} {btn:?}");
                state.pointer_events += 1;
            }
            wl_pointer::Event::Leave { .. } => eprintln!("[client] pointer left"),
            _ => {}
        }
    }
}

impl Dispatch<wl_keyboard::WlKeyboard, ()> for State {
    fn event(
        state: &mut Self,
        _: &wl_keyboard::WlKeyboard,
        event: wl_keyboard::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        match event {
            wl_keyboard::Event::Enter { .. } => eprintln!("[client] keyboard focus gained"),
            wl_keyboard::Event::Leave { .. } => eprintln!("[client] keyboard focus lost"),
            wl_keyboard::Event::Key {
                key,
                state: key_state,
                ..
            } => {
                state.key_events += 1;
                eprintln!("[client] key {key} {key_state:?}");
            }
            _ => {}
        }
    }
}

impl Dispatch<zxdg_toplevel_decoration_v1::ZxdgToplevelDecorationV1, ()> for State {
    fn event(
        _: &mut Self,
        _: &zxdg_toplevel_decoration_v1::ZxdgToplevelDecorationV1,
        event: zxdg_toplevel_decoration_v1::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<State>,
    ) {
        if let zxdg_toplevel_decoration_v1::Event::Configure { mode } = event {
            eprintln!("[client] decorations: {mode:?}");
        }
    }
}

delegate_noop!(State: ignore xdg_positioner::XdgPositioner);
delegate_noop!(State: ignore zxdg_decoration_manager_v1::ZxdgDecorationManagerV1);
delegate_noop!(State: ignore wl_compositor::WlCompositor);
delegate_noop!(State: ignore wl_surface::WlSurface);
delegate_noop!(State: ignore wl_shm::WlShm);
delegate_noop!(State: ignore wl_shm_pool::WlShmPool);
delegate_noop!(State: ignore wl_buffer::WlBuffer);

fn main() {
    let conn = Connection::connect_to_env()
        .expect("no Wayland compositor — set WAYLAND_DISPLAY to the klaku socket");
    let display = conn.display();
    let mut queue = conn.new_event_queue::<State>();
    let qh = queue.handle();
    display.get_registry(&qh, ());

    let mut state = State {
        compositor: None,
        shm: None,
        wm_base: None,
        seat: None,
        decoration_manager: None,
        configured: false,
        closed: false,
        size: (WIDTH, HEIGHT),
        pointer_events: 0,
        key_events: 0,
        popup_configured: false,
        popup_done: false,
        frame_done: false,
    };

    queue.roundtrip(&mut state).expect("registry roundtrip");
    eprintln!(
        "[client] globals: compositor={} shm={} wm_base={} seat={}",
        state.compositor.is_some(),
        state.shm.is_some(),
        state.wm_base.is_some(),
        state.seat.is_some()
    );

    let compositor = state.compositor.clone().expect("no wl_compositor");
    let shm = state.shm.clone().expect("no wl_shm");
    let wm_base = state.wm_base.clone().expect("no xdg_wm_base");

    let surface = compositor.create_surface(&qh, ());
    let xdg_surface = wm_base.get_xdg_surface(&surface, &qh, Role::Toplevel);
    let toplevel = xdg_surface.get_toplevel(&qh, ());
    toplevel.set_title("klaku test client".into());
    toplevel.set_app_id("dev.klaku.testclient".into());

    // Asked for before the first commit so the mode is settled by the time the
    // shell first lays the window out; asking later makes chrome pop in.
    let decoration = state.decoration_manager.as_ref().map(|manager| {
        let decoration = manager.get_toplevel_decoration(&toplevel, &qh, ());
        decoration.set_mode(zxdg_toplevel_decoration_v1::Mode::ServerSide);
        decoration
    });
    if decoration.is_none() {
        eprintln!("[client] no xdg-decoration global; the shell will not draw chrome");
    }

    surface.commit();

    // The compositor must configure us before we may attach a buffer.
    while !state.configured {
        queue.blocking_dispatch(&mut state).expect("configure");
    }
    eprintln!("[client] configured");

    // The pool is sized for the largest window we will ever draw, so a resize
    // only re-creates the wl_buffer view onto it rather than the mapping.
    const MAX: usize = 4096 * 2160 * 4;
    let file = tempfile().expect("shm file");
    file.set_len(MAX as u64).expect("size shm file");
    // SAFETY: the file is ours, just made and sized; the compositor reads
    // it, and only this process writes it.
    let mut map = unsafe { MmapMut::map_mut(&file).expect("mmap shm file") };
    let pool = shm.create_pool(file.as_fd(), MAX as i32, &qh, ());

    let mut current = state.size;
    let mut buffer = new_buffer(&pool, &qh, 0, current);

    // `--popup` opens a menu-shaped popup anchored under the top-left corner,
    // so popup plumbing can be exercised without a toolkit. Real menus need a
    // click; this needs nothing.
    let want_popup = std::env::args().any(|a| a == "--popup");
    let mut popup: Option<(
        wl_surface::WlSurface,
        xdg_popup::XdgPopup,
        wl_buffer::WlBuffer,
    )> = None;

    let start = Instant::now();
    let mut frames = 0u32;

    while !state.closed {
        if state.size != current {
            current = state.size;
            buffer.destroy();
            buffer = new_buffer(&pool, &qh, 0, current);
        }

        if want_popup && popup.is_none() && frames == 30 {
            popup = Some(open_popup(&compositor, &wm_base, &xdg_surface, &pool, &qh));
        }

        // The compositor dismissed it; drop the objects so the next press does
        // not find a stale surface.
        if state.popup_done {
            if let Some((popup_surface, popup_object, popup_buffer)) = popup.take() {
                popup_object.destroy();
                popup_surface.destroy();
                popup_buffer.destroy();
            }
            state.popup_done = false;
            state.popup_configured = false;
        }

        if let Some((popup_surface, _, popup_buffer)) = popup.as_ref() {
            if state.popup_configured {
                draw_popup(&mut map);
                popup_surface.attach(Some(popup_buffer), 0, 0);
                popup_surface.damage(0, 0, POPUP.0, POPUP.1);
                popup_surface.commit();
            }
        }

        draw(&mut map, current, start.elapsed().as_secs_f32());

        // Ask to be told when the compositor wants the next frame, before the
        // commit that carries the request. This is what paces the loop: a
        // client that just commits in a loop and waits for "some event" is at
        // the mercy of whichever events happen to arrive, which on a real
        // compositor means it only advances when the pointer moves.
        surface.frame(&qh, ());
        surface.attach(Some(&buffer), 0, 0);
        surface.damage(0, 0, current.0, current.1);
        surface.commit();

        frames += 1;
        if frames.is_multiple_of(30) {
            eprintln!("[client] committed {frames} frames");
        }

        // blocking_dispatch, not dispatch_pending: the latter only drains
        // events already read into the queue and never touches the socket, so
        // the client goes deaf to everything the compositor sends after
        // startup.
        state.frame_done = false;
        while !state.frame_done && !state.closed {
            queue.blocking_dispatch(&mut state).expect("dispatch");
        }
    }

    eprintln!(
        "[client] closed after {frames} frames, {} pointer events, {} key events",
        state.pointer_events, state.key_events
    );
}

/// Anchors a popup under the top-left of the toplevel and commits it empty:
/// a popup may not attach a buffer until the compositor has configured it.
fn open_popup(
    compositor: &wl_compositor::WlCompositor,
    wm_base: &xdg_wm_base::XdgWmBase,
    parent: &xdg_surface::XdgSurface,
    pool: &wl_shm_pool::WlShmPool,
    qh: &QueueHandle<State>,
) -> (
    wl_surface::WlSurface,
    xdg_popup::XdgPopup,
    wl_buffer::WlBuffer,
) {
    let positioner = wm_base.create_positioner(qh, ());
    positioner.set_size(POPUP.0, POPUP.1);
    // A one-pixel anchor rect 40px in, which is roughly where a menu button
    // sits. The compositor resolves this against the parent's window geometry.
    positioner.set_anchor_rect(40, 8, 1, 1);
    positioner.set_anchor(xdg_positioner::Anchor::BottomLeft);
    positioner.set_gravity(xdg_positioner::Gravity::BottomRight);

    let popup_surface = compositor.create_surface(qh, ());
    let popup_xdg = wm_base.get_xdg_surface(&popup_surface, qh, Role::Popup);
    let popup = popup_xdg.get_popup(Some(parent), &positioner, qh, ());
    positioner.destroy();

    popup_surface.commit();
    eprintln!("[client] opened popup");

    let buffer = new_buffer(pool, qh, POPUP_OFFSET as i32, POPUP);
    (popup_surface, popup, buffer)
}

fn new_buffer(
    pool: &wl_shm_pool::WlShmPool,
    qh: &QueueHandle<State>,
    offset: i32,
    (width, height): (i32, i32),
) -> wl_buffer::WlBuffer {
    pool.create_buffer(
        offset,
        width,
        height,
        width * 4,
        wl_shm::Format::Argb8888,
        qh,
        (),
    )
}

/// A flat bordered panel, drawn where the popup's buffer lives in the pool.
/// Deliberately unlike the toplevel's gradient, so the two are easy to tell
/// apart in a screenshot.
fn draw_popup(map: &mut MmapMut) {
    let (width, height) = POPUP;
    for y in 0..height {
        for x in 0..width {
            let i = POPUP_OFFSET + ((y * width + x) * 4) as usize;
            let edge = x < 2 || y < 2 || x >= width - 2 || y >= height - 2;
            let (b, g, r) = if edge { (90, 70, 20) } else { (36, 28, 18) };
            map[i] = b;
            map[i + 1] = g;
            map[i + 2] = r;
            map[i + 3] = 255;
        }
    }
}

/// A moving diagonal gradient, so a static screenshot still proves motion when
/// compared across frames.
fn draw(map: &mut MmapMut, (width, height): (i32, i32), t: f32) {
    let phase = (t * 60.0) as i32;
    for y in 0..height {
        for x in 0..width {
            let i = ((y * width + x) * 4) as usize;
            let v = ((x + y + phase) % 256) as u8;
            // ARGB8888 little-endian: B, G, R, A in memory order.
            map[i] = v;
            map[i + 1] = (255 - v) / 2;
            map[i + 2] = 255 - v;
            map[i + 3] = 255;
        }
    }
}

/// `tempfile::tempfile` without the dependency: an unlinked file in the
/// runtime dir, which is what shm pools want anyway.
fn tempfile() -> std::io::Result<std::fs::File> {
    let dir = std::env::var("XDG_RUNTIME_DIR").unwrap_or_else(|_| "/tmp".into());
    let path = format!("{dir}/klaku-test-client-{}", std::process::id());
    let file = std::fs::OpenOptions::new()
        .read(true)
        .write(true)
        .create(true)
        .truncate(true)
        .open(&path)?;
    std::fs::remove_file(&path)?;
    Ok(file)
}
