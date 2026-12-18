//! Server state and the globals clients discover.

use std::collections::{HashMap, HashSet};
use std::sync::atomic::AtomicBool;
use std::sync::Arc;

use smithay::backend::allocator::{Format as DrmFormat, Fourcc, Modifier};
use smithay::input::keyboard::XkbConfig;
use smithay::input::{Seat, SeatState};
use smithay::output::{Mode as OutputMode, Output, PhysicalProperties, Scale, Subpixel};
use smithay::reexports::wayland_server::backend::{ClientData, ClientId, DisconnectReason};
use smithay::reexports::wayland_server::protocol::wl_buffer::WlBuffer;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;
use smithay::reexports::wayland_server::DisplayHandle;
use smithay::utils::Transform;
use smithay::wayland::compositor::{CompositorClientState, CompositorState};
use smithay::wayland::cursor_shape::CursorShapeManagerState;
use smithay::wayland::dmabuf::{DmabufFeedbackBuilder, DmabufGlobal, DmabufState};
use smithay::wayland::output::OutputManagerState;
use smithay::wayland::selection::data_device::DataDeviceState;
use smithay::wayland::shell::xdg::decoration::XdgDecorationState;
use smithay::wayland::shell::xdg::{PopupSurface, ToplevelSurface, XdgShellState};
use smithay::wayland::shm::ShmState;
use winit::event_loop::EventLoopProxy;

use crate::cursor::{ClientCursor, SharedCursor};
use crate::surfaces::SharedRegistry;
use crate::KlakuEvent;

/// Size handed to every new toplevel. Real window management comes later; for
/// now every client gets the same box.
pub const DEFAULT_SIZE: (i32, i32) = (800, 500);

pub struct ServerState {
    pub compositor: CompositorState,
    pub shm: ShmState,
    pub xdg: XdgShellState,
    pub _xdg_decoration: XdgDecorationState,
    pub seat_state: SeatState<ServerState>,
    pub data_device: DataDeviceState,
    pub dmabuf_state: DmabufState,
    pub _dmabuf_global: DmabufGlobal,
    pub _output_manager: OutputManagerState,

    pub registry: SharedRegistry,
    /// Raised whenever a texture's pixels changed, so the render side knows to
    /// tell the engine. Cleared by the render side.
    pub frame_available: Arc<AtomicBool>,
    pub dh: DisplayHandle,
    /// Wakes the winit loop so the render side can react on its own thread.
    pub proxy: EventLoopProxy<KlakuEvent>,

    pub seat: Seat<ServerState>,
    /// Texture id to surface. Lives here rather than in the shared registry
    /// because Wayland objects must not leave this thread.
    pub surfaces: HashMap<i64, WlSurface>,
    /// Texture id to toplevel, for requests that travel back to the client.
    pub toplevels: HashMap<i64, ToplevelSurface>,
    /// Texture id to popup, so a menu can be dismissed by texture.
    pub popups: HashMap<i64, PopupSurface>,
    /// Each surface's buffer, by surface id, held from its commit until a
    /// newer one replaces it, the surface takes it away, or the surface is
    /// destroyed: then it is released, and the client may draw in it again.
    /// Released any sooner, a toolkit that keeps its buffers' state (GTK's
    /// does) finds one it still counts as ours handed back, and fails.
    pub held: HashMap<u32, WlBuffer>,
    /// The client's cursor, for the winit thread to show.
    pub cursor: SharedCursor,
    /// The surface a client draws its cursor on, while it does.
    pub cursor_surface: Option<WlSurface>,
    /// What each cursor surface last drew, by surface id: a client draws its
    /// cursor before it says that surface is its cursor.
    pub cursor_images: HashMap<u32, ClientCursor>,
    /// Named cursors, which the compositor draws for the client.
    pub _cursor_shape: CursorShapeManagerState,
    /// Surface the pointer is currently over, tracked so enter/leave are only
    /// emitted on change.
    pub pointer_focus: Option<WlSurface>,
    /// Protocol requests we received and dropped, as (request, surface id).
    /// Only used to log each gap once — clients repeat these constantly.
    pub unhandled_requests: HashSet<(&'static str, u32)>,
}

#[derive(Default)]
pub struct KlakuClientState {
    pub compositor: CompositorClientState,
}

impl ClientData for KlakuClientState {
    fn initialized(&self, _id: ClientId) {}
    fn disconnected(&self, _id: ClientId, _reason: DisconnectReason) {}
}

impl ServerState {
    pub fn new(
        dh: &DisplayHandle,
        registry: SharedRegistry,
        cursor: SharedCursor,
        frame_available: Arc<AtomicBool>,
        proxy: EventLoopProxy<KlakuEvent>,
    ) -> Result<Self, String> {
        let mut seat_state = SeatState::new();

        // Toolkits query the seat's capabilities during startup and give up if
        // there is no keyboard -- GTK asserts outright.
        let mut seat: Seat<ServerState> = seat_state.new_wl_seat(dh, "klaku-seat");
        seat.add_keyboard(XkbConfig::default(), 200, 25)
            .map_err(|e| format!("add keyboard: {e}"))?;
        seat.add_pointer();

        let (dmabuf_state, dmabuf_global) = new_dmabuf_state(dh);
        create_output(dh);

        Ok(ServerState {
            compositor: CompositorState::new::<ServerState>(dh),
            shm: ShmState::new::<ServerState>(dh, Vec::new()),
            xdg: XdgShellState::new::<ServerState>(dh),
            _xdg_decoration: XdgDecorationState::new::<ServerState>(dh),
            data_device: DataDeviceState::new::<ServerState>(dh),
            dmabuf_state,
            _dmabuf_global: dmabuf_global,
            _output_manager: OutputManagerState::new_with_xdg_output::<ServerState>(dh),
            seat_state,
            registry,
            frame_available,
            dh: dh.clone(),
            proxy,
            seat,
            surfaces: HashMap::new(),
            toplevels: HashMap::new(),
            popups: HashMap::new(),
            held: HashMap::new(),
            cursor,
            cursor_surface: None,
            cursor_images: HashMap::new(),
            _cursor_shape: CursorShapeManagerState::new::<ServerState>(dh),
            pointer_focus: None,
            unhandled_requests: HashSet::new(),
        })
    }
}

fn new_dmabuf_state(dh: &DisplayHandle) -> (DmabufState, DmabufGlobal) {
    // Implicit modifiers only. Advertising INVALID lets the driver pick its
    // own tiling, which is what clients do by default and avoids negotiating a
    // modifier list we have no way to validate yet.
    let mut state = DmabufState::new();
    let formats = [Fourcc::Argb8888, Fourcc::Xrgb8888].map(|code| DrmFormat {
        code,
        modifier: Modifier::Invalid,
    });

    // Version 4 with feedback, not the plain v3 global. v3 advertises formats
    // but never says which GPU to allocate on, so Mesa cannot pick a device
    // and clients silently fall back to shm ("failed to get driver name for
    // fd -1"). The feedback's main device is what makes dmabuf get used.
    let global = match render_node_device() {
        Some(main_device) => {
            match DmabufFeedbackBuilder::new(main_device, formats.iter().copied()).build() {
                Ok(feedback) => {
                    state.create_global_with_default_feedback::<ServerState>(dh, &feedback)
                }
                Err(e) => {
                    eprintln!("[wayland] dmabuf feedback unavailable ({e}); shm only");
                    state.create_global::<ServerState>(dh, formats.iter().copied())
                }
            }
        }
        None => {
            eprintln!("[wayland] no DRM render node found; shm only");
            state.create_global::<ServerState>(dh, formats.iter().copied())
        }
    };

    (state, global)
}

/// The DRM render node clients should allocate against.
///
/// Taken from the device node rather than from EGL because the server starts
/// before the window and its EGL display exist. Single-GPU assumption: the
/// first render node wins.
fn render_node_device() -> Option<u64> {
    use std::os::unix::fs::MetadataExt;

    let mut nodes: Vec<_> = std::fs::read_dir("/dev/dri")
        .ok()?
        .filter_map(|e| e.ok())
        .map(|e| e.path())
        .filter(|p| {
            p.file_name()
                .and_then(|n| n.to_str())
                .is_some_and(|n| n.starts_with("renderD"))
        })
        .collect();
    nodes.sort();

    let node = nodes.first()?;
    let rdev = std::fs::metadata(node).ok()?.rdev();
    eprintln!("[wayland] dmabuf main device: {}", node.display());
    Some(rdev)
}

/// Without an output, GTK finds no monitor and bails before it ever commits a
/// buffer.
fn create_output(dh: &DisplayHandle) {
    let output = Output::new(
        "klaku-0".to_string(),
        PhysicalProperties {
            size: (0, 0).into(),
            subpixel: Subpixel::Unknown,
            make: "klaku".to_string(),
            model: "nested".to_string(),
        },
    );
    let mode = OutputMode {
        size: (1920, 1200).into(),
        refresh: 60_000,
    };
    output.change_current_state(
        Some(mode),
        Some(Transform::Normal),
        Some(Scale::Integer(1)),
        Some((0, 0).into()),
    );
    output.set_preferred(mode);
    output.create_global::<ServerState>(dh);
}
