//! State shared between the Wayland server thread and the render side.
//!
//! The server thread never touches GL, and the raster thread never touches
//! Wayland objects. They meet here: the server copies committed pixels in, and
//! the external texture callback reads them out and uploads them. A mutex is
//! plenty at this scale, and it keeps the GL context bound to exactly one
//! thread.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use smithay::backend::allocator::dmabuf::Dmabuf;

use crate::channels::{PopupEntry, SubsurfaceEntry, WindowEntry, WindowsMessage};

/// How a client delivered its pixels.
///
/// `Shm` costs a CPU copy and a swizzle per frame. `Dma` is the GPU buffer
/// itself: nothing is copied, and the raster thread imports it as an EGLImage
/// and samples it directly.
pub enum Content {
    None,
    Shm(Vec<u8>),
    Dma(Dmabuf),
}

impl Content {
    pub fn is_none(&self) -> bool {
        matches!(self, Content::None)
    }
}

/// The pixels a client last committed, plus what the uploader needs to detect
/// changes.
///
/// Shared by windows and popups because compositing doesn't distinguish them: a
/// menu is a buffer with a texture id like any other. Only placement and chrome
/// differ, and those live on the types below.
pub struct Buffered {
    /// Also used as the Flutter external texture id.
    pub texture_id: i64,
    pub width: i32,
    pub height: i32,
    pub content: Content,
    /// The visible bounds within the buffer: x, y, width, height.
    ///
    /// Clients that draw their own decorations put the drop shadow inside the
    /// buffer and mark the rest with `set_window_geometry`. Menus do this as
    /// much as toplevels do, which is why it's on the buffer rather than the
    /// window.
    pub crop: (i32, i32, i32, i32),
    /// Incremented on every commit; the uploader compares it with what it last
    /// saw.
    pub generation: u64,
}

impl Buffered {
    fn new(texture_id: i64) -> Self {
        Buffered {
            texture_id,
            width: 0,
            height: 0,
            content: Content::None,
            crop: (0, 0, 0, 0),
            generation: 0,
        }
    }
}

/// One client toplevel window.
pub struct ClientWindow {
    pub buf: Buffered,
    pub title: String,
    pub app_id: String,
    /// True when the client accepted server-side decorations, so the shell
    /// should draw a title bar. Clients that never negotiate (GTK) are assumed
    /// to draw their own.
    pub server_decorated: bool,
}

impl ClientWindow {
    fn new(texture_id: i64) -> Self {
        ClientWindow {
            buf: Buffered::new(texture_id),
            title: String::from("Untitled"),
            app_id: String::new(),
            server_decorated: false,
        }
    }
}

/// A menu, tooltip or dropdown.
///
/// Popups aren't windows: they have no title, get no chrome, and are positioned
/// against their parent rather than in the work area. The parent may itself be
/// a popup (a submenu), so the shell resolves the chain.
pub struct ClientPopup {
    pub buf: Buffered,
    /// The texture of the surface this popup is attached to.
    pub parent_texture_id: i64,
    /// Top-left relative to the parent's window geometry, in logical pixels.
    /// The positioner has already resolved anchor, gravity and offset into
    /// this.
    pub x: i32,
    pub y: i32,
    /// Creation order, used for dismissal: clicking in a menu closes the
    /// submenus it opened, and clicking outside closes all of them.
    pub seq: u64,
}

/// Part of a window or popup drawn on its own surface: a popover, a video, an
/// embedded view.
///
/// It's positioned against its parent's surface (not its window geometry) and
/// drawn directly above it, so it stays with its window in the stacking order.
pub struct ClientSubsurface {
    pub buf: Buffered,
    /// The texture of the surface it belongs to: a window, a popup or another
    /// subsurface.
    pub parent_texture_id: i64,
    /// Top-left relative to the parent surface's top-left, in logical pixels.
    pub x: i32,
    pub y: i32,
    /// Creation order, so a subsurface's parent is always sent before it.
    pub seq: u64,
}

#[derive(Default)]
pub struct Registry {
    next_texture_id: i64,
    /// Keyed by the wl_surface's protocol id.
    windows: HashMap<u32, ClientWindow>,
    /// Popups, keyed the same way. Kept separate from windows so nothing that
    /// walks the window list (such as the panel's window entries) has to
    /// remember to skip menus.
    popups: HashMap<u32, ClientPopup>,
    next_popup_seq: u64,
    /// Subsurfaces, keyed the same way.
    subsurfaces: HashMap<u32, ClientSubsurface>,
    next_subsurface_seq: u64,
    /// Set when a window is added, removed or retitled, i.e. when Dart needs a
    /// new window list. Pixel updates alone don't set it.
    pub list_dirty: bool,
}

impl Registry {
    pub fn new() -> Self {
        Registry {
            // Flutter texture ids are arbitrary but must be non-zero here so
            // that "no texture yet" can stay expressible as None on the Dart
            // side.
            next_texture_id: 1,
            ..Default::default()
        }
    }

    pub fn add(&mut self, surface_id: u32) -> i64 {
        let texture_id = self.next_texture_id;
        self.next_texture_id += 1;
        self.windows
            .insert(surface_id, ClientWindow::new(texture_id));
        self.list_dirty = true;
        texture_id
    }

    pub fn remove(&mut self, surface_id: u32) -> Option<i64> {
        let removed = self.windows.remove(&surface_id).map(|w| w.buf.texture_id);
        if removed.is_some() {
            self.list_dirty = true;
        }
        removed
    }

    pub fn add_popup(&mut self, surface_id: u32, parent_texture_id: i64, x: i32, y: i32) -> i64 {
        let texture_id = self.next_texture_id;
        self.next_texture_id += 1;
        self.next_popup_seq += 1;
        self.popups.insert(
            surface_id,
            ClientPopup {
                buf: Buffered::new(texture_id),
                parent_texture_id,
                x,
                y,
                seq: self.next_popup_seq,
            },
        );
        self.list_dirty = true;
        texture_id
    }

    pub fn remove_popup(&mut self, surface_id: u32) -> Option<i64> {
        let removed = self.popups.remove(&surface_id).map(|p| p.buf.texture_id);
        if removed.is_some() {
            self.list_dirty = true;
        }
        removed
    }

    pub fn move_popup(&mut self, surface_id: u32, x: i32, y: i32) {
        if let Some(p) = self.popups.get_mut(&surface_id) {
            if (p.x, p.y) != (x, y) {
                p.x = x;
                p.y = y;
                self.list_dirty = true;
            }
        }
    }

    pub fn add_subsurface(&mut self, surface_id: u32, parent_texture_id: i64) -> i64 {
        let texture_id = self.next_texture_id;
        self.next_texture_id += 1;
        self.next_subsurface_seq += 1;
        self.subsurfaces.insert(
            surface_id,
            ClientSubsurface {
                buf: Buffered::new(texture_id),
                parent_texture_id,
                x: 0,
                y: 0,
                seq: self.next_subsurface_seq,
            },
        );
        self.list_dirty = true;
        texture_id
    }

    pub fn is_subsurface(&self, surface_id: u32) -> bool {
        self.subsurfaces.contains_key(&surface_id)
    }

    pub fn remove_subsurface(&mut self, surface_id: u32) -> Option<i64> {
        let removed = self
            .subsurfaces
            .remove(&surface_id)
            .map(|s| s.buf.texture_id);
        if removed.is_some() {
            self.list_dirty = true;
        }
        removed
    }

    pub fn move_subsurface(&mut self, surface_id: u32, x: i32, y: i32) {
        if let Some(s) = self.subsurfaces.get_mut(&surface_id) {
            if (s.x, s.y) != (x, y) {
                s.x = x;
                s.y = y;
                self.list_dirty = true;
            }
        }
    }

    /// Handles a surface detaching its buffer, which is how a subsurface (e.g.
    /// a popover) is hidden: there's nothing to draw until it attaches another.
    pub fn unmap(&mut self, surface_id: u32) {
        if let Some(buf) = self.buffer_mut(surface_id) {
            if buf.width != 0 || buf.height != 0 {
                buf.width = 0;
                buf.height = 0;
                buf.content = Content::None;
                self.list_dirty = true;
            }
        }
    }

    /// The texture id for a surface of any kind. Used to resolve a popup's or
    /// subsurface's parent, which can be any kind.
    pub fn texture_of(&self, surface_id: u32) -> Option<i64> {
        self.windows
            .get(&surface_id)
            .map(|w| w.buf.texture_id)
            .or_else(|| self.popups.get(&surface_id).map(|p| p.buf.texture_id))
            .or_else(|| self.subsurfaces.get(&surface_id).map(|s| s.buf.texture_id))
    }

    /// The buffer for any composited surface.
    pub fn buffer_mut(&mut self, surface_id: u32) -> Option<&mut Buffered> {
        if let Some(w) = self.windows.get_mut(&surface_id) {
            return Some(&mut w.buf);
        }
        if let Some(p) = self.popups.get_mut(&surface_id) {
            return Some(&mut p.buf);
        }
        self.subsurfaces.get_mut(&surface_id).map(|s| &mut s.buf)
    }

    /// The popups to dismiss when the pointer goes down over `texture_id`,
    /// deepest first. A press inside a popup closes only the popups it opened;
    /// a press anywhere else closes the whole chain.
    pub fn popups_to_dismiss(&self, texture_id: Option<i64>) -> Vec<u32> {
        let below = texture_id
            .and_then(|id| self.popups.values().find(|p| p.buf.texture_id == id))
            .map(|p| p.seq)
            .unwrap_or(0);

        let mut doomed: Vec<_> = self
            .popups
            .iter()
            .filter(|(_, p)| p.seq > below)
            .map(|(surface_id, p)| (p.seq, *surface_id))
            .collect();
        doomed.sort_by_key(|entry| std::cmp::Reverse(entry.0));
        doomed.into_iter().map(|(_, id)| id).collect()
    }

    pub fn has_popups(&self) -> bool {
        !self.popups.is_empty()
    }

    /// The buffer for a texture id, whichever kind of surface owns it.
    pub fn by_texture(&self, texture_id: i64) -> Option<&Buffered> {
        self.windows
            .values()
            .map(|w| &w.buf)
            .chain(self.popups.values().map(|p| &p.buf))
            .chain(self.subsurfaces.values().map(|s| &s.buf))
            .find(|b| b.texture_id == texture_id)
    }

    /// Every texture the engine should have registered: windows, popups and
    /// subsurfaces alike, since all are composited.
    pub fn texture_ids(&self) -> Vec<i64> {
        self.windows
            .values()
            .map(|w| w.buf.texture_id)
            .chain(self.popups.values().map(|p| p.buf.texture_id))
            .chain(self.subsurfaces.values().map(|s| s.buf.texture_id))
            .collect()
    }

    pub fn set_server_decorated(&mut self, surface_id: u32, server_side: bool) {
        if let Some(w) = self.windows.get_mut(&surface_id) {
            if w.server_decorated != server_side {
                w.server_decorated = server_side;
                self.list_dirty = true;
            }
        }
    }

    /// Sets a window's title. Returns true if it changed.
    pub fn set_title(&mut self, surface_id: u32, title: String) -> bool {
        let Some(w) = self.windows.get_mut(&surface_id) else {
            return false;
        };
        if w.title == title {
            return false;
        }
        w.title = title;
        self.list_dirty = true;
        true
    }

    pub fn set_app_id(&mut self, surface_id: u32, app_id: String) {
        if let Some(w) = self.windows.get_mut(&surface_id) {
            if w.app_id != app_id {
                w.app_id = app_id;
                self.list_dirty = true;
            }
        }
    }

    /// The payload for the `klaku/windows` channel.
    pub fn to_message(&self) -> WindowsMessage {
        WindowsMessage {
            windows: self
                .windows
                .values()
                .map(|w| WindowEntry {
                    texture_id: w.buf.texture_id,
                    title: w.title.clone(),
                    app_id: w.app_id.clone(),
                    width: w.buf.width,
                    height: w.buf.height,
                    server_decorated: w.server_decorated,
                    crop_x: w.buf.crop.0,
                    crop_y: w.buf.crop.1,
                    crop_width: if w.buf.crop.2 > 0 {
                        w.buf.crop.2
                    } else {
                        w.buf.width
                    },
                    crop_height: if w.buf.crop.3 > 0 {
                        w.buf.crop.3
                    } else {
                        w.buf.height
                    },
                })
                .collect(),
            popups: {
                // Parents before children, so the shell can resolve a submenu
                // against a menu it has already placed in one pass.
                let mut popups: Vec<_> = self.popups.values().collect();
                popups.sort_by_key(|p| p.seq);
                popups
                    .into_iter()
                    .map(|p| PopupEntry {
                        texture_id: p.buf.texture_id,
                        parent_texture_id: p.parent_texture_id,
                        x: p.x,
                        y: p.y,
                        width: p.buf.width,
                        height: p.buf.height,
                        crop_x: p.buf.crop.0,
                        crop_y: p.buf.crop.1,
                        crop_width: if p.buf.crop.2 > 0 {
                            p.buf.crop.2
                        } else {
                            p.buf.width
                        },
                        crop_height: if p.buf.crop.3 > 0 {
                            p.buf.crop.3
                        } else {
                            p.buf.height
                        },
                    })
                    .collect()
            },
            subsurfaces: {
                // Parents before children, as popups are.
                let mut subsurfaces: Vec<_> = self.subsurfaces.values().collect();
                subsurfaces.sort_by_key(|s| s.seq);
                subsurfaces
                    .into_iter()
                    .map(|s| SubsurfaceEntry {
                        texture_id: s.buf.texture_id,
                        parent_texture_id: s.parent_texture_id,
                        x: s.x,
                        y: s.y,
                        width: s.buf.width,
                        height: s.buf.height,
                    })
                    .collect()
            },
        }
    }
}

pub type SharedRegistry = Arc<Mutex<Registry>>;

pub fn shared() -> SharedRegistry {
    Arc::new(Mutex::new(Registry::new()))
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Surface ids stand in for real wl_surfaces; only the parent and sequence
    /// bookkeeping is under test.
    fn menu_chain() -> (Registry, i64, i64, i64) {
        let mut reg = Registry::new();
        let window = reg.add(10);
        let menu = reg.add_popup(11, window, 0, 30);
        let submenu = reg.add_popup(12, menu, 120, 8);
        (reg, window, menu, submenu)
    }

    #[test]
    fn a_press_outside_every_popup_closes_the_whole_chain() {
        let (reg, window, _, _) = menu_chain();
        // Deepest first: a client may treat losing a parent before its child
        // as a protocol error.
        assert_eq!(reg.popups_to_dismiss(Some(window)), vec![12, 11]);
        assert_eq!(reg.popups_to_dismiss(None), vec![12, 11]);
    }

    #[test]
    fn a_press_inside_a_menu_closes_only_what_that_menu_opened() {
        let (reg, _, menu, submenu) = menu_chain();
        assert_eq!(reg.popups_to_dismiss(Some(menu)), vec![12]);
        assert!(reg.popups_to_dismiss(Some(submenu)).is_empty());
    }

    /// Popups are composited like windows, but must not appear anywhere windows
    /// are counted, such as the panel.
    #[test]
    fn popups_are_not_windows() {
        let (reg, _, _, submenu) = menu_chain();
        let message = reg.to_message();
        assert_eq!(message.windows.len(), 1);
        assert_eq!(message.popups.len(), 2);
        // Parents before children, so the shell resolves in one pass.
        assert_eq!(message.popups[1].texture_id, submenu);
        assert_eq!(
            message.popups[1].parent_texture_id,
            message.popups[0].texture_id
        );
        assert_eq!(reg.texture_ids().len(), 3);
    }
}
