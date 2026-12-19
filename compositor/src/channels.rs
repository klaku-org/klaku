//! The wire format between the compositor and the shell.
//!
//! Kept in one place so both directions are visible together, and so the Dart
//! side has a single file to mirror. It's JSON over platform channels: the
//! traffic is control-plane only (window lists and layout, not per-frame data),
//! so encoding cost doesn't matter and legibility is worth a lot.

use serde::{Deserialize, Serialize};

/// Compositor → shell: which windows exist.
pub const WINDOWS_CHANNEL: &str = "klaku/windows";

/// Shell → compositor: where those windows ended up on screen.
pub const LAYOUT_CHANNEL: &str = "klaku/layout";

/// Shell → compositor: act on a window.
pub const REQUESTS_CHANNEL: &str = "klaku/requests";

/// Compositor → shell: a client requested a move or resize it can't perform
/// itself.
pub const GESTURES_CHANNEL: &str = "klaku/gestures";

#[derive(Debug, Serialize)]
pub struct WindowsMessage {
    pub windows: Vec<WindowEntry>,
    /// Parents before children, so a submenu can be positioned against a menu
    /// the shell has already placed.
    pub popups: Vec<PopupEntry>,
    /// Parents before children, like `popups`.
    pub subsurfaces: Vec<SubsurfaceEntry>,
}

/// Part of a window or popup on its own surface, drawn directly above its
/// parent at its offset from the parent surface's top-left. The whole buffer is
/// shown, since subsurfaces have no window geometry. Zero-sized while hidden.
#[derive(Debug, Serialize)]
pub struct SubsurfaceEntry {
    #[serde(rename = "textureId")]
    pub texture_id: i64,
    #[serde(rename = "parentTextureId")]
    pub parent_texture_id: i64,
    /// Top-left relative to the parent surface's, in logical pixels.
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
#[derive(Debug, Serialize)]
pub struct PopupEntry {
    #[serde(rename = "textureId")]
    pub texture_id: i64,
    #[serde(rename = "parentTextureId")]
    pub parent_texture_id: i64,
    /// Top-left relative to the parent's window geometry, in logical pixels.
    pub x: i32,
    pub y: i32,
    pub width: i32,
    pub height: i32,
    /// The visible region within the buffer, as on [`WindowEntry`]. Menus
    /// include their own drop shadow just as toplevels do.
    #[serde(rename = "cropX")]
    pub crop_x: i32,
    #[serde(rename = "cropY")]
    pub crop_y: i32,
    #[serde(rename = "cropWidth")]
    pub crop_width: i32,
    #[serde(rename = "cropHeight")]
    pub crop_height: i32,
}

#[derive(Debug, Serialize)]
pub struct WindowEntry {
    #[serde(rename = "textureId")]
    pub texture_id: i64,
    pub title: String,
    #[serde(rename = "appId")]
    pub app_id: String,
    /// Buffer size in pixels, which is also the surface's logical size while
    /// the buffer scale is 1.
    pub width: i32,
    pub height: i32,
    /// True when the shell should draw a title bar for this window.
    #[serde(rename = "serverDecorated")]
    pub server_decorated: bool,

    /// The visible region within the buffer. Equal to the whole buffer unless
    /// the client set a window geometry, which clients with their own
    /// decorations do to exclude their drop shadow.
    #[serde(rename = "cropX")]
    pub crop_x: i32,
    #[serde(rename = "cropY")]
    pub crop_y: i32,
    #[serde(rename = "cropWidth")]
    pub crop_width: i32,
    #[serde(rename = "cropHeight")]
    pub crop_height: i32,
}

/// Where the shell painted each window's content, in **physical** pixels.
///
/// The shell owns layout and chrome, so only it knows where a client's texture
/// actually landed. The compositor needs those rectangles to decide which
/// client a pointer event belongs to, so the shell publishes them and the
/// compositor routes without a round trip per event.
#[derive(Debug, Default, Deserialize)]
pub struct LayoutMessage {
    /// Bottom to top: the last entry that contains a point wins.
    #[serde(default)]
    pub windows: Vec<ContentRect>,
    /// Texture id of the window with keyboard focus, if any.
    #[serde(default)]
    pub focused: Option<i64>,
}

#[derive(Debug, Clone, Copy, Deserialize)]
pub struct ContentRect {
    #[serde(rename = "textureId")]
    pub texture_id: i64,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

impl ContentRect {
    pub fn contains(&self, x: f64, y: f64) -> bool {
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
    pub fn to_surface_local(self, x: f64, y: f64, window: (i32, i32, i32, i32)) -> (f64, f64) {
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

/// A client asking the shell to move or resize its window.
///
/// A client that draws its own title bar can't move itself, since only the
/// shell knows where windows are. Dragging a GTK header bar sends
/// `xdg_toplevel.move`, and dragging its edge `xdg_toplevel.resize`; this
/// message carries either to the shell, which performs it.
#[derive(Debug, Serialize)]
pub struct GestureMessage {
    /// `move` or `resize`.
    #[serde(rename = "type")]
    pub kind: &'static str,
    #[serde(rename = "textureId")]
    pub texture_id: i64,
    /// For a resize, the edge or corner being dragged, named as the shell's
    /// `WindowEdge` names it: `northWest`, `south`, ….
    #[serde(skip_serializing_if = "Option::is_none")]
    pub edge: Option<&'static str>,
    /// Distinguishes repeats: two identical requests are two separate drags.
    pub serial: u64,
}

/// An action the shell wants performed on a client window.
///
/// These become xdg-toplevel requests. The shell can only ask; the client
/// decides. A close request is just a request, and a well-behaved app may show
/// a "save changes?" dialog instead of exiting.
#[derive(Debug, Clone, Deserialize)]
#[serde(tag = "type", rename_all = "camelCase")]
pub enum ShellRequest {
    Close {
        #[serde(rename = "textureId")]
        texture_id: i64,
    },
    /// Size in **physical** pixels, matching what the client renders into.
    Resize {
        #[serde(rename = "textureId")]
        texture_id: i64,
        width: i32,
        height: i32,
    },
    Maximize {
        #[serde(rename = "textureId")]
        texture_id: i64,
        maximized: bool,
        /// Size to restore to, or fill, in physical pixels.
        width: i32,
        height: i32,
    },
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shell_requests_parse_from_dart() {
        let close: ShellRequest =
            serde_json::from_str(r#"{"type":"close","textureId":3}"#).unwrap();
        assert!(matches!(close, ShellRequest::Close { texture_id: 3 }));

        let resize: ShellRequest =
            serde_json::from_str(r#"{"type":"resize","textureId":1,"width":800,"height":600}"#)
                .unwrap();
        assert!(matches!(
            resize,
            ShellRequest::Resize {
                texture_id: 1,
                width: 800,
                height: 600
            }
        ));
    }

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
