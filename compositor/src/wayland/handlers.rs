//! Protocol handler implementations.
//!
//! Every `impl` here answers Smithay's question "what should the compositor do
//! when a client does X". The policy is deliberately thin: state lives in
//! [`ServerState`], and buffer handling in [`super::buffers`].

use log::debug;
use std::sync::atomic::Ordering;

use smithay::backend::allocator::dmabuf::Dmabuf;
use smithay::input::pointer::{CursorImageStatus, CursorImageSurfaceData};
use smithay::input::{Seat, SeatHandler, SeatState};
use smithay::reexports::wayland_server::protocol::wl_buffer::WlBuffer;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;
use smithay::reexports::wayland_server::{Client, Resource};
use smithay::wayland::buffer::BufferHandler;
use smithay::wayland::compositor::{
    get_children, get_parent, get_role, with_states, BufferAssignment, CompositorClientState,
    CompositorHandler, CompositorState, SubsurfaceCachedState, SurfaceAttributes, SUBSURFACE_ROLE,
};
use smithay::wayland::dmabuf::{DmabufGlobal, DmabufHandler, DmabufState, ImportNotifier};
use smithay::wayland::output::OutputHandler;
use smithay::wayland::seat::CURSOR_IMAGE_ROLE;
use smithay::wayland::selection::data_device::{
    ClientDndGrabHandler, DataDeviceHandler, DataDeviceState, ServerDndGrabHandler,
};
use smithay::wayland::selection::SelectionHandler;
use smithay::wayland::shell::xdg::XdgToplevelSurfaceData;
use smithay::wayland::shm::{ShmHandler, ShmState};
use smithay::wayland::tablet_manager::TabletSeatHandler;
use smithay::{
    delegate_compositor, delegate_cursor_shape, delegate_data_device, delegate_dmabuf,
    delegate_output, delegate_seat, delegate_shm,
};

use super::buffers;
use super::state::{KlakuClientState, ServerState};
use crate::cursor::{self, ClientCursor};
use crate::surfaces::Content;
use crate::KlakuEvent;

impl CompositorHandler for ServerState {
    fn compositor_state(&mut self) -> &mut CompositorState {
        &mut self.compositor
    }

    fn client_compositor_state<'a>(&self, client: &'a Client) -> &'a CompositorClientState {
        &client
            .get_data::<KlakuClientState>()
            .expect("client without klaku state")
            .compositor
    }

    fn commit(&mut self, surface: &WlSurface) {
        let surface_id = surface.id().protocol_id();
        self.update_metadata(surface, surface_id);
        self.track_subsurface(surface, surface_id);
        // A parent's commit is when its subsurfaces' positions take effect.
        for child in get_children(surface) {
            self.track_subsurface(&child, child.id().protocol_id());
        }

        let removed = with_states(surface, |states| {
            matches!(
                states
                    .cached_state
                    .get::<SurfaceAttributes>()
                    .current()
                    .buffer,
                Some(BufferAssignment::Removed)
            )
        });
        if removed {
            self.release_held(surface_id);
            self.registry.lock().unwrap().unmap(surface_id);
            let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
            return;
        }

        let Some(committed) = buffers::take_committed(surface) else {
            return;
        };
        if let Some(old) = self.held.insert(surface_id, committed.buffer.clone()) {
            if old != committed.buffer {
                old.release();
            }
        }

        if get_role(surface) == Some(CURSOR_IMAGE_ROLE) {
            self.cursor_drawn(surface, surface_id, &committed);
            return;
        }

        let texture_id = {
            let mut reg = self.registry.lock().unwrap();

            // Windows, popups and subsurfaces composite; anything else that
            // commits -- a cursor -- is not drawn. Registering those produced
            // phantom entries with no title.
            let Some(buf) = reg.buffer_mut(surface_id) else {
                return;
            };

            let crop = committed
                .crop
                .map(|c| (c.loc.x, c.loc.y, c.size.w, c.size.h))
                .unwrap_or(buf.crop);

            // A surface's size reaches us only by committing a buffer, so the
            // shell has to be told the list changed when it does. Without this
            // a popup is announced before it has any pixels, reports a size of
            // zero, and is never heard from again -- and a client that resizes
            // itself keeps the shell's old geometry.
            let resized =
                (buf.width, buf.height, buf.crop) != (committed.width, committed.height, crop);
            if resized {
                debug!(
                    "surface {surface_id} buffer {}x{} visible {crop:?}",
                    committed.width, committed.height
                );
            }

            buf.width = committed.width;
            buf.height = committed.height;
            buf.crop = crop;
            buf.content = committed.content;
            buf.generation += 1;

            let texture_id = buf.texture_id;
            reg.list_dirty |= resized;
            texture_id
        };

        // Remembered so input routing can turn a texture id back into the
        // surface it belongs to.
        self.surfaces.insert(texture_id, surface.clone());

        crate::frame_debug::count(&crate::frame_debug::COMMITS);
        self.frame_available.store(true, Ordering::Release);
        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
    }

    fn destroyed(&mut self, surface: &WlSurface) {
        let surface_id = surface.id().protocol_id();
        self.release_held(surface_id);
        self.cursor_images.remove(&surface_id);
        let removed = self.registry.lock().unwrap().remove_subsurface(surface_id);
        if let Some(texture_id) = removed {
            self.surfaces.remove(&texture_id);
            let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
        }
    }
}

impl ServerState {
    /// Handles a cursor surface drawing: stores the image, and shows it if that
    /// surface is currently the cursor.
    fn cursor_drawn(
        &mut self,
        surface: &WlSurface,
        surface_id: u32,
        committed: &buffers::Committed,
    ) {
        let Content::Shm(rgba) = &committed.content else {
            // A cursor drawn on the GPU is not read back; the default stands
            // in for it.
            return;
        };
        let hotspot = with_states(surface, |states| {
            states
                .data_map
                .get::<CursorImageSurfaceData>()
                .and_then(|data| data.lock().ok().map(|a| a.hotspot))
                .unwrap_or_default()
        });
        let image = ClientCursor::Image {
            rgba: rgba.clone(),
            width: committed.width as u16,
            height: committed.height as u16,
            hotspot: (hotspot.x.max(0) as u16, hotspot.y.max(0) as u16),
        };
        self.cursor_images.insert(surface_id, image.clone());
        if self.cursor_surface.as_ref() == Some(surface) {
            cursor::set(&self.cursor, image);
            let _ = self.proxy.send_event(KlakuEvent::CursorChanged);
        }
    }

    /// Releases the buffer held for a surface, if there is one.
    fn release_held(&mut self, surface_id: u32) {
        if let Some(buffer) = self.held.remove(&surface_id) {
            if buffer.is_alive() {
                buffer.release();
            }
        }
    }

    /// Registers a subsurface at its first commit, once its parent is known,
    /// and tracks its position as the client changes it.
    fn track_subsurface(&mut self, surface: &WlSurface, surface_id: u32) {
        if get_role(surface) != Some(SUBSURFACE_ROLE) {
            return;
        }
        let location = with_states(surface, |states| {
            states
                .cached_state
                .get::<SubsurfaceCachedState>()
                .current()
                .location
        });
        let mut reg = self.registry.lock().unwrap();
        if !reg.is_subsurface(surface_id) {
            let parent = get_parent(surface).and_then(|p| reg.texture_of(p.id().protocol_id()));
            let Some(parent) = parent else {
                return;
            };
            let texture_id = reg.add_subsurface(surface_id, parent);
            debug!("new subsurface (surface {surface_id}) of texture {parent}");
            drop(reg);
            self.surfaces.insert(texture_id, surface.clone());
            reg = self.registry.lock().unwrap();
        }
        reg.move_subsurface(surface_id, location.x, location.y);
    }

    /// Titles can arrive after mapping, so they're re-read on every commit.
    fn update_metadata(&mut self, surface: &WlSurface, surface_id: u32) {
        let meta = with_states(surface, |states| {
            states
                .data_map
                .get::<XdgToplevelSurfaceData>()
                .and_then(|d| d.lock().ok())
                .map(|d| (d.title.clone(), d.app_id.clone()))
        });

        let Some((title, app_id)) = meta else {
            return;
        };
        let mut reg = self.registry.lock().unwrap();
        if let Some(title) = title {
            if reg.set_title(surface_id, title.clone()) {
                debug!("surface {surface_id} titled {title:?}");
            }
        }
        if let Some(app_id) = app_id {
            reg.set_app_id(surface_id, app_id);
        }
    }
}

impl SeatHandler for ServerState {
    type KeyboardFocus = WlSurface;
    type PointerFocus = WlSurface;
    type TouchFocus = WlSurface;

    fn seat_state(&mut self) -> &mut SeatState<ServerState> {
        &mut self.seat_state
    }

    fn focus_changed(&mut self, _seat: &Seat<Self>, _focused: Option<&WlSurface>) {}
    /// Handles a client setting its cursor: a named shape, hidden, or a surface
    /// it draws, which is shown as that surface last drew.
    fn cursor_image(&mut self, _seat: &Seat<Self>, image: CursorImageStatus) {
        self.cursor_surface = None;
        let cursor = match image {
            CursorImageStatus::Hidden => ClientCursor::Hidden,
            CursorImageStatus::Named(icon) => ClientCursor::Named(icon),
            CursorImageStatus::Surface(surface) => {
                let id = surface.id().protocol_id();
                self.cursor_surface = Some(surface);
                match self.cursor_images.get(&id) {
                    Some(image) => image.clone(),
                    None => return,
                }
            }
        };
        cursor::set(&self.cursor, cursor);
        let _ = self.proxy.send_event(KlakuEvent::CursorChanged);
    }
}

impl OutputHandler for ServerState {}

// Named cursors (cursor-shape-v1) are a seat's, which tablets have too;
// there are no tablets yet, so nothing to do for theirs.
impl TabletSeatHandler for ServerState {}
delegate_cursor_shape!(ServerState);

impl DmabufHandler for ServerState {
    fn dmabuf_state(&mut self) -> &mut DmabufState {
        &mut self.dmabuf_state
    }

    /// Accepting here only promises the buffer is well-formed. The real import
    /// happens on the raster thread, where a GL context exists.
    fn dmabuf_imported(
        &mut self,
        _global: &DmabufGlobal,
        _dmabuf: Dmabuf,
        notifier: ImportNotifier,
    ) {
        let _ = notifier.successful::<ServerState>();
    }
}

// GTK refuses to map a window without a data device, even if nothing is ever
// dragged. Empty implementations satisfy the handshake.
impl SelectionHandler for ServerState {
    type SelectionUserData = ();
}

impl DataDeviceHandler for ServerState {
    fn data_device_state(&self) -> &DataDeviceState {
        &self.data_device
    }
}

impl ClientDndGrabHandler for ServerState {}
impl ServerDndGrabHandler for ServerState {}

impl BufferHandler for ServerState {
    fn buffer_destroyed(&mut self, _buffer: &WlBuffer) {}
}

impl ShmHandler for ServerState {
    fn shm_state(&self) -> &ShmState {
        &self.shm
    }
}

delegate_compositor!(ServerState);
delegate_shm!(ServerState);
delegate_seat!(ServerState);
delegate_output!(ServerState);
delegate_data_device!(ServerState);
delegate_dmabuf!(ServerState);
