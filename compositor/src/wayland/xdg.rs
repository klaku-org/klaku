//! xdg-shell and xdg-decoration: the window-management protocol.
//!
//! Split out of [`super::handlers`] because this is where our coverage map
//! lives. Every request in the protocol appears below, including the ones we
//! do not act on yet — those call [`ServerState::unhandled`] rather than
//! inheriting Smithay's default body.
//!
//! That is deliberate. Smithay gives most of `XdgShellHandler` a default
//! implementation, so an unimplemented request is indistinguishable from a
//! handled one: the client's menu simply never opens and nothing says why.
//! Writing the stubs out costs a few lines and turns every gap into a log
//! line the first time a real app hits it.
//!
//! Requests with no callback at all cannot be covered here. `set_max_size`
//! and `set_min_size` land in `SurfaceCachedState` without ever reaching the
//! handler, so the fact that we ignore them is recorded in TODO.txt instead.

use std::time::{SystemTime, UNIX_EPOCH};

use smithay::reexports::wayland_protocols::xdg::decoration::zv1::server::zxdg_toplevel_decoration_v1::Mode as DecorationMode;
use smithay::reexports::wayland_protocols::xdg::shell::server::xdg_toplevel;
use smithay::reexports::wayland_server::protocol::{wl_output, wl_seat, wl_surface};
use smithay::reexports::wayland_server::Resource;
use smithay::utils::{Logical, Point, Serial};
use smithay::wayland::shell::xdg::decoration::XdgDecorationHandler;
use smithay::wayland::shell::xdg::{
    PopupSurface, PositionerState, ToplevelSurface, XdgShellHandler, XdgShellState,
};

use super::state::{ServerState, DEFAULT_SIZE};
use crate::KlakuEvent;

impl ServerState {
    /// Records a protocol request we receive but do not act on.
    ///
    /// Deduplicated per surface: `set_parent` and friends can arrive on every
    /// configure, and a log line per frame would bury everything else.
    pub fn unhandled(&mut self, request: &'static str, surface: &wl_surface::WlSurface) {
        let surface_id = surface.id().protocol_id();
        if self.unhandled_requests.insert((request, surface_id)) {
            eprintln!("[wayland] unhandled {request} (surface {surface_id})");
        }
    }

    fn set_decoration_mode(&mut self, toplevel: &ToplevelSurface, mode: DecorationMode) {
        let surface_id = toplevel.wl_surface().id().protocol_id();
        let server_side = mode == DecorationMode::ServerSide;
        self.registry
            .lock()
            .unwrap()
            .set_server_decorated(surface_id, server_side);
        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
    }
}

impl XdgShellHandler for ServerState {
    fn xdg_shell_state(&mut self) -> &mut XdgShellState {
        &mut self.xdg
    }

    fn new_toplevel(&mut self, surface: ToplevelSurface) {
        let surface_id = surface.wl_surface().id().protocol_id();
        let texture_id = self.registry.lock().unwrap().add(surface_id);
        self.toplevels.insert(texture_id, surface.clone());

        surface.with_pending_state(|state| {
            state.size = Some(DEFAULT_SIZE.into());
        });
        surface.send_configure();

        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
        eprintln!("[wayland] new toplevel (surface {surface_id})");
    }

    /// The client wants its window moved. Only the shell knows where windows
    /// are, so this is forwarded rather than handled: the compositor does not
    /// own placement.
    fn move_request(&mut self, surface: ToplevelSurface, _seat: wl_seat::WlSeat, _serial: Serial) {
        let surface_id = surface.wl_surface().id().protocol_id();
        let texture_id = self
            .toplevels
            .iter()
            .find(|(_, t)| t.wl_surface().id().protocol_id() == surface_id)
            .map(|(id, _)| *id);

        if let Some(texture_id) = texture_id {
            eprintln!("[wayland] client asked to move texture {texture_id}");
            let _ = self.proxy.send_event(KlakuEvent::MoveRequest(texture_id));
        }
    }

    fn toplevel_destroyed(&mut self, surface: ToplevelSurface) {
        let surface_id = surface.wl_surface().id().protocol_id();
        if let Some(texture_id) = self.registry.lock().unwrap().remove(surface_id) {
            self.surfaces.remove(&texture_id);
            self.toplevels.remove(&texture_id);
        }
        if self.pointer_focus.as_ref() == Some(surface.wl_surface()) {
            self.pointer_focus = None;
        }
        self.unhandled_requests.retain(|(_, id)| *id != surface_id);
        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
        eprintln!("[wayland] toplevel gone (surface {surface_id})");
    }

    /// Menus, tooltips, combo boxes.
    ///
    /// The positioner has already resolved anchor, gravity and offset into a
    /// rectangle relative to the parent's window geometry, so all we keep is
    /// that offset — the shell turns it into a screen position, since only it
    /// knows where the parent was painted.
    fn new_popup(&mut self, surface: PopupSurface, positioner: PositionerState) {
        let surface_id = surface.wl_surface().id().protocol_id();

        let parent_texture = surface
            .get_parent_surface()
            .map(|parent| parent.id().protocol_id())
            .and_then(|parent_id| self.registry.lock().unwrap().texture_of(parent_id));

        // A popup whose parent we never registered has nothing to hang off.
        // Dismissing it immediately is better than leaving the client waiting
        // on a configure that will never come.
        let Some(parent_texture) = parent_texture else {
            eprintln!("[wayland] popup (surface {surface_id}) has no known parent; dismissing");
            surface.send_popup_done();
            return;
        };

        let geometry = positioner.get_geometry();
        surface.with_pending_state(|state| {
            state.geometry = geometry;
        });

        let texture_id = self.registry.lock().unwrap().add_popup(
            surface_id,
            parent_texture,
            geometry.loc.x,
            geometry.loc.y,
        );
        self.popups.insert(texture_id, surface.clone());

        // A popup may not attach a buffer before it is configured.
        if let Err(e) = surface.send_configure() {
            eprintln!("[wayland] popup configure rejected: {e}");
            self.registry.lock().unwrap().remove_popup(surface_id);
            self.popups.remove(&texture_id);
            return;
        }

        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
        eprintln!(
            "[wayland] new popup (surface {surface_id}) {}x{} at {},{} of texture {parent_texture}",
            geometry.size.w, geometry.size.h, geometry.loc.x, geometry.loc.y
        );
    }

    /// A popup asking to own the pointer until dismissed.
    ///
    /// We do not install a Wayland popup grab. Dismissal is what a grab is
    /// observably for, and that is handled explicitly on button press in
    /// [`super::input`], which already knows which surface the pointer was
    /// over. What a grab also does is let a held button travel: a menu
    /// opened by a press is chosen from by letting go over an item. The
    /// press began an implicit grab on the window it landed on, which would
    /// keep the pointer, and the release, there; it is ended, so the
    /// pointer follows the router onto the menu and lets go on the item.
    fn grab(&mut self, _surface: PopupSurface, _seat: wl_seat::WlSeat, serial: Serial) {
        if let Some(pointer) = self.seat.get_pointer() {
            if pointer.is_grabbed() {
                let time = SystemTime::now()
                    .duration_since(UNIX_EPOCH)
                    .map(|d| d.as_millis() as u32)
                    .unwrap_or(0);
                pointer.unset_grab(self, serial, time);
            }
        }
    }

    /// The client moved a popup that is already up — a submenu flipping to the
    /// other side of its parent as it nears a screen edge, usually.
    fn reposition_request(
        &mut self,
        surface: PopupSurface,
        positioner: PositionerState,
        token: u32,
    ) {
        let surface_id = surface.wl_surface().id().protocol_id();
        let geometry = positioner.get_geometry();

        surface.with_pending_state(|state| {
            state.geometry = geometry;
        });
        self.registry
            .lock()
            .unwrap()
            .move_popup(surface_id, geometry.loc.x, geometry.loc.y);
        surface.send_repositioned(token);

        if let Err(e) = surface.send_configure() {
            eprintln!("[wayland] popup reposition rejected: {e}");
            return;
        }
        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
    }

    fn popup_destroyed(&mut self, surface: PopupSurface) {
        let surface_id = surface.wl_surface().id().protocol_id();
        if let Some(texture_id) = self.registry.lock().unwrap().remove_popup(surface_id) {
            self.surfaces.remove(&texture_id);
            self.popups.remove(&texture_id);
        }
        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
    }

    /// A client dragging its own resize edge, as a Klaku app's grips do:
    /// forwarded to the shell, which resizes the window as it does by its
    /// own grips, as [`Self::move_request`] is.
    fn resize_request(
        &mut self,
        surface: ToplevelSurface,
        _seat: wl_seat::WlSeat,
        _serial: Serial,
        edges: xdg_toplevel::ResizeEdge,
    ) {
        use xdg_toplevel::ResizeEdge;
        let edge = match edges {
            ResizeEdge::Top => "north",
            ResizeEdge::Bottom => "south",
            ResizeEdge::Left => "west",
            ResizeEdge::Right => "east",
            ResizeEdge::TopLeft => "northWest",
            ResizeEdge::TopRight => "northEast",
            ResizeEdge::BottomLeft => "southWest",
            ResizeEdge::BottomRight => "southEast",
            _ => return,
        };
        let surface_id = surface.wl_surface().id().protocol_id();
        let texture_id = self
            .toplevels
            .iter()
            .find(|(_, t)| t.wl_surface().id().protocol_id() == surface_id)
            .map(|(id, _)| *id);
        if let Some(texture_id) = texture_id {
            eprintln!("[wayland] client asked to resize texture {texture_id} by {edge}");
            let _ = self
                .proxy
                .send_event(KlakuEvent::ResizeRequest(texture_id, edge));
        }
    }

    // ---- not handled yet -------------------------------------------------
    //
    // Everything below is a real request from a real client that we currently
    // drop. Ordered roughly by how much a user would notice.

    /// The maximize button in a client's own title bar.
    ///
    /// The configure is still sent because the protocol requires an answer;
    /// what is missing is the resize that should accompany it. The shell's own
    /// maximize path does not come through here — it arrives as a
    /// `ShellRequest`, which is why maximize appears to work.
    fn maximize_request(&mut self, surface: ToplevelSurface) {
        self.unhandled("xdg_toplevel.set_maximized", surface.wl_surface());
        surface.send_configure();
    }

    fn unmaximize_request(&mut self, surface: ToplevelSurface) {
        self.unhandled("xdg_toplevel.unset_maximized", surface.wl_surface());
        surface.send_configure();
    }

    fn fullscreen_request(
        &mut self,
        surface: ToplevelSurface,
        _output: Option<wl_output::WlOutput>,
    ) {
        self.unhandled("xdg_toplevel.set_fullscreen", surface.wl_surface());
        surface.send_configure();
    }

    fn unfullscreen_request(&mut self, surface: ToplevelSurface) {
        self.unhandled("xdg_toplevel.unset_fullscreen", surface.wl_surface());
        surface.send_configure();
    }

    /// Needs a minimized lifecycle the compositor can apply. The shell already
    /// has one; nothing connects the two.
    fn minimize_request(&mut self, surface: ToplevelSurface) {
        self.unhandled("xdg_toplevel.set_minimized", surface.wl_surface());
    }

    /// Right-click on a client's title bar. The menu belongs to the
    /// compositor, so this is ours to draw and we draw nothing.
    fn show_window_menu(
        &mut self,
        surface: ToplevelSurface,
        _seat: wl_seat::WlSeat,
        _serial: Serial,
        _location: Point<i32, Logical>,
    ) {
        self.unhandled("xdg_toplevel.show_window_menu", surface.wl_surface());
    }

    /// Dialogs declare their parent here. We render them as independent
    /// windows, so they neither stay above the parent nor move with it.
    fn parent_changed(&mut self, surface: ToplevelSurface) {
        self.unhandled("xdg_toplevel.set_parent", surface.wl_surface());
    }

    // Notification hooks below are intentionally left at their defaults: they
    // report state we already read from the surface on commit, or lifecycle
    // events we have no use for. They are not gaps.
    //   new_client, client_pong, client_destroyed, ack_configure,
    //   title_changed, app_id_changed
}

/// Who draws the title bar.
///
/// We ask for server-side so the shell's chrome is the only chrome. A client
/// may refuse — GTK in particular always draws its own — and then the shell
/// must not draw a second title bar on top of it.
///
/// A client that never binds this protocol is declaring the same thing: the
/// spec says an absent decoration object means the client decorates itself.
/// That is why [`crate::surfaces::ClientWindow`] defaults to not
/// server-decorated.
impl XdgDecorationHandler for ServerState {
    fn new_decoration(&mut self, toplevel: ToplevelSurface) {
        toplevel.with_pending_state(|state| {
            state.decoration_mode = Some(DecorationMode::ServerSide);
        });
        toplevel.send_pending_configure();
        self.set_decoration_mode(&toplevel, DecorationMode::ServerSide);
    }

    fn request_mode(&mut self, toplevel: ToplevelSurface, mode: DecorationMode) {
        eprintln!("[wayland] client asked for {mode:?} decorations");
        toplevel.with_pending_state(|state| {
            state.decoration_mode = Some(mode);
        });
        toplevel.send_pending_configure();
        self.set_decoration_mode(&toplevel, mode);
    }

    fn unset_mode(&mut self, toplevel: ToplevelSurface) {
        toplevel.with_pending_state(|state| {
            state.decoration_mode = Some(DecorationMode::ServerSide);
        });
        toplevel.send_pending_configure();
        self.set_decoration_mode(&toplevel, DecorationMode::ServerSide);
    }
}

smithay::delegate_xdg_shell!(ServerState);
smithay::delegate_xdg_decoration!(ServerState);
