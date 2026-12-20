//! What the shell and the compositor say to each other, as Rust types and
//! functions that `flutter_rust_bridge_codegen` turns into Dart
//! (`apps/desktop/lib/src/rust/`), so both sides are checked against one
//! definition at compile time. The shell runs in this process and calls these
//! functions directly, through `dart:ffi`.
//!
//! The traffic is window lists and rectangles, never pixels, which reach the
//! shell as textures. Everything public here is bridged, so helpers the rest of
//! the compositor uses are `pub(crate)`.

use crate::bridge;
use crate::frb_generated::StreamSink;
use crate::wayland::ShellRequest;

/// Every window, popup and subsurface, sent again whenever one changes.
#[derive(Clone)]
pub struct Windows {
    pub windows: Vec<Window>,
    /// Parents before children, so a submenu can be positioned against a menu
    /// the shell has already placed.
    pub popups: Vec<Popup>,
    /// Parents before children, like `popups`.
    pub subsurfaces: Vec<Subsurface>,
}

#[derive(Clone)]
pub struct Window {
    pub texture_id: i64,
    pub title: String,
    pub app_id: String,
    /// Buffer size in pixels, which is also the surface's logical size while
    /// the buffer scale is 1.
    pub width: i32,
    pub height: i32,
    /// True when the shell should draw a title bar for this window.
    pub server_decorated: bool,
    /// The visible region within the buffer. It is the whole buffer unless the
    /// client set a window geometry, which clients with their own decorations
    /// do to exclude their drop shadow.
    pub crop: Crop,
}

/// A rectangle within a buffer, in its pixels.
#[derive(Clone, Copy)]
pub struct Crop {
    pub x: i32,
    pub y: i32,
    pub width: i32,
    pub height: i32,
}

/// A menu, tooltip or dropdown attached to a window or another popup.
///
/// It has no title or decoration flag, since popups get neither. What it has
/// that a window doesn't is a parent and an offset: the client's positioner
/// decided where it goes relative to its parent, and only the shell knows where
/// the parent ended up on screen.
#[derive(Clone)]
pub struct Popup {
    pub texture_id: i64,
    pub parent_texture_id: i64,
    /// Top-left relative to the parent's window geometry, in logical pixels.
    pub x: i32,
    pub y: i32,
    pub width: i32,
    pub height: i32,
    /// The visible region within the buffer, as on [`Window`]. Menus include
    /// their own drop shadow just as toplevels do.
    pub crop: Crop,
}

/// Part of a window or popup on its own surface, drawn directly above its
/// parent at its offset from the parent surface's top-left. The whole buffer is
/// shown, since subsurfaces have no window geometry. Zero-sized while hidden.
#[derive(Clone)]
pub struct Subsurface {
    pub texture_id: i64,
    pub parent_texture_id: i64,
    /// Top-left relative to the parent surface's, in logical pixels.
    pub x: i32,
    pub y: i32,
    pub width: i32,
    pub height: i32,
}

/// The edge or corner of a window that a client asks to be resized from.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Edge {
    NorthWest,
    North,
    NorthEast,
    West,
    East,
    SouthWest,
    South,
    SouthEast,
}

/// A client asking the shell to resize its window from an edge, as dragging a
/// GTK window's own border does (`xdg_toplevel.resize`). Only the shell knows
/// where windows are, so it carries the resize out.
pub struct Resize {
    pub texture_id: i64,
    pub edge: Edge,
}

/// Where the shell painted one window's content, in **physical** pixels.
///
/// The shell owns layout and chrome, so only it knows where a client's texture
/// actually landed. The compositor needs those rectangles to decide which
/// client a pointer event belongs to, so the shell publishes them and the
/// compositor routes without a round trip per event.
#[derive(Debug, Clone, Copy)]
pub struct ContentRect {
    pub texture_id: i64,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

impl ContentRect {
    pub(crate) fn contains(&self, x: f64, y: f64) -> bool {
        x >= self.x && y >= self.y && x < self.x + self.width && y < self.y + self.height
    }

    /// Maps a physical screen point into surface-local logical coordinates.
    ///
    /// The shell draws a client's window, its window geometry within the
    /// buffer (`window`: x, y, width, height), scaled to fit the content
    /// rect: this undoes the scale, which rarely matches once a HiDPI scale
    /// factor is involved, and adds the window's offset, which a client
    /// that draws its shadow round its window has. Scaling into the whole
    /// buffer instead puts every press of such a client a shadow's width
    /// off: a drag on its header still lands, a click on a button misses.
    pub(crate) fn to_surface_local(
        self,
        x: f64,
        y: f64,
        window: (i32, i32, i32, i32),
    ) -> (f64, f64) {
        let (wx, wy, ww, wh) = (
            window.0 as f64,
            window.1 as f64,
            window.2 as f64,
            window.3 as f64,
        );
        if self.width <= 0.0 || self.height <= 0.0 {
            return (0.0, 0.0);
        }
        (
            wx + (x - self.x) / self.width * ww,
            wy + (y - self.y) / self.height * wh,
        )
    }
}

/// Streams the window list to the shell: the last one at once, then each new
/// one. A second call, as after a hot restart, replaces the first's stream.
#[flutter_rust_bridge::frb(sync)]
pub fn windows(sink: StreamSink<Windows>) {
    bridge::watch_windows(sink);
}

/// Streams the ids of windows whose client asked to be moved, as dragging a
/// client's own title bar does (`xdg_toplevel.move`).
#[flutter_rust_bridge::frb(sync)]
pub fn move_requests(sink: StreamSink<i64>) {
    bridge::watch_moves(sink);
}

/// Streams clients' requests to be resized from an edge.
#[flutter_rust_bridge::frb(sync)]
pub fn resize_requests(sink: StreamSink<Resize>) {
    bridge::watch_resizes(sink);
}

/// Publishes where the shell painted each client's content, bottom to top (the
/// last rectangle that contains a point wins), and which window has the
/// keyboard, if any.
#[flutter_rust_bridge::frb(sync)]
pub fn show_content(windows: Vec<ContentRect>, focused: Option<i64>) {
    bridge::show_content(windows, focused);
}

/// Asks a window's client to close. The client may show a "save changes?"
/// dialog instead.
#[flutter_rust_bridge::frb(sync)]
pub fn close(texture_id: i64) {
    bridge::request(ShellRequest::Close { texture_id });
}

/// Asks a window's client to redraw at a size, in **physical** pixels, which
/// is what the client renders into.
#[flutter_rust_bridge::frb(sync)]
pub fn resize(texture_id: i64, width: i32, height: i32) {
    bridge::request(ShellRequest::Resize {
        texture_id,
        width,
        height,
    });
}

/// Tells a window's client that it now fills the desk, or no longer does, and
/// the size to draw at, in physical pixels.
#[flutter_rust_bridge::frb(sync)]
pub fn maximize(texture_id: i64, maximized: bool, width: i32, height: i32) {
    bridge::request(ShellRequest::Maximize {
        texture_id,
        maximized,
        width,
        height,
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A client that draws its shadow around its window: the point maps into
    /// its window, offset by the shadow, not into its whole buffer.
    #[test]
    fn surface_local_mapping_lands_in_the_window_within_the_buffer() {
        let rect = ContentRect {
            texture_id: 1,
            x: 100.0,
            y: 100.0,
            width: 800.0,
            height: 500.0,
        };
        let (x, y) = rect.to_surface_local(236.0, 122.0, (26, 23, 800, 500));
        assert!((x - 162.0).abs() < 0.01, "got {x}");
        assert!((y - 45.0).abs() < 0.01, "got {y}");
    }

    /// The shell reports content rects in physical pixels; a client renders at
    /// its own buffer size. Anything that assumes they match is wrong on a
    /// HiDPI output.
    #[test]
    fn surface_local_mapping_undoes_display_scaling() {
        let rect = ContentRect {
            texture_id: 1,
            x: 10.0,
            y: 20.0,
            width: 640.0,
            height: 480.0,
        };
        let (x, y) = rect.to_surface_local(330.0, 260.0, (0, 0, 320, 240));
        assert!((x - 160.0).abs() < 0.01, "got {x}");
        assert!((y - 120.0).abs() < 0.01, "got {y}");
    }
}
