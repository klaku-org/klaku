//! The pointer's look: a client's over its own content, the shell's
//! everywhere else.
//!
//! A client says what its cursor is (`wl_pointer.set_cursor`, or a named
//! shape over cursor-shape-v1), on the Wayland thread, into
//! [`SharedCursor`]. The shell says what its own is over Flutter's
//! `flutter/mousecursor` channel: the resize arrows over a window's grips,
//! a hand over a button. The winit thread shows one or the other as the
//! pointer moves on or off a client. Nested, the host compositor draws it.

use std::sync::{Arc, Mutex};

use smithay::input::pointer::CursorIcon;

/// What a client asked its cursor to be.
#[derive(Clone, PartialEq)]
pub enum ClientCursor {
    Named(CursorIcon),
    /// Drawn by the client: RGBA pixels, and the point in them that is the
    /// pointer's tip.
    Image {
        rgba: Vec<u8>,
        width: u16,
        height: u16,
        hotspot: (u16, u16),
    },
    Hidden,
}

/// The client's cursor and a count of its changes, so the winit thread can
/// tell a new image from the one it already made a cursor of.
pub struct CursorState {
    pub cursor: ClientCursor,
    pub generation: u64,
}

pub type SharedCursor = Arc<Mutex<CursorState>>;

pub fn shared() -> SharedCursor {
    Arc::new(Mutex::new(CursorState {
        cursor: ClientCursor::Named(CursorIcon::Default),
        generation: 0,
    }))
}

/// Sets the client's cursor, counting the change.
pub fn set(shared: &SharedCursor, cursor: ClientCursor) {
    if let Ok(mut state) = shared.lock() {
        if state.cursor != cursor {
            state.cursor = cursor;
            state.generation += 1;
        }
    }
}

pub const MOUSE_CURSOR_CHANNEL: &str = "flutter/mousecursor";

/// The cursor a `flutter/mousecursor` message asks for, if it is the
/// `activateSystemCursor` call: `None` for anything else, `Some(None)` for
/// the `none` kind, which hides it.
///
/// The channel speaks Flutter's standard method codec: the method's name,
/// then its arguments, here a map with `device` and `kind`.
pub fn shell_cursor(message: &[u8]) -> Option<Option<CursorIcon>> {
    let mut reader = Reader {
        bytes: message,
        at: 0,
    };
    let Value::String(method) = reader.value()? else {
        return None;
    };
    if method != "activateSystemCursor" {
        return None;
    }
    let Value::Map(args) = reader.value()? else {
        return None;
    };
    let kind = args
        .into_iter()
        .find_map(|(key, value)| match (key, value) {
            (Value::String(key), Value::String(kind)) if key == "kind" => Some(kind),
            _ => None,
        })?;
    Some(icon_for(&kind))
}

/// Flutter's names for system cursors, as `SystemMouseCursors` has them.
fn icon_for(kind: &str) -> Option<CursorIcon> {
    Some(match kind {
        "none" => return None,
        "click" => CursorIcon::Pointer,
        "text" => CursorIcon::Text,
        "verticalText" => CursorIcon::VerticalText,
        "forbidden" | "noDrop" => CursorIcon::NotAllowed,
        "grab" => CursorIcon::Grab,
        "grabbing" => CursorIcon::Grabbing,
        "wait" => CursorIcon::Wait,
        "progress" => CursorIcon::Progress,
        "precise" => CursorIcon::Crosshair,
        "cell" => CursorIcon::Cell,
        "help" => CursorIcon::Help,
        "contextMenu" => CursorIcon::ContextMenu,
        "alias" => CursorIcon::Alias,
        "copy" => CursorIcon::Copy,
        "move" => CursorIcon::Move,
        "allScroll" => CursorIcon::AllScroll,
        "zoomIn" => CursorIcon::ZoomIn,
        "zoomOut" => CursorIcon::ZoomOut,
        "resizeLeft" => CursorIcon::WResize,
        "resizeRight" => CursorIcon::EResize,
        "resizeUp" => CursorIcon::NResize,
        "resizeDown" => CursorIcon::SResize,
        "resizeUpLeft" => CursorIcon::NwResize,
        "resizeUpRight" => CursorIcon::NeResize,
        "resizeDownLeft" => CursorIcon::SwResize,
        "resizeDownRight" => CursorIcon::SeResize,
        "resizeLeftRight" => CursorIcon::EwResize,
        "resizeUpDown" => CursorIcon::NsResize,
        "resizeUpLeftDownRight" => CursorIcon::NwseResize,
        "resizeUpRightDownLeft" => CursorIcon::NeswResize,
        "resizeColumn" => CursorIcon::ColResize,
        "resizeRow" => CursorIcon::RowResize,
        _ => CursorIcon::Default,
    })
}

/// The reply to a method call that succeeded with nothing to return: the
/// success envelope, then null.
pub const SUCCESS_NULL: [u8; 2] = [0, 0];

/// The values of Flutter's standard message codec this channel uses; what
/// it does not look into (null, booleans, numbers) is read past as `Other`.
enum Value {
    Other,
    String(String),
    Map(Vec<(Value, Value)>),
}

struct Reader<'a> {
    bytes: &'a [u8],
    at: usize,
}

impl Reader<'_> {
    fn byte(&mut self) -> Option<u8> {
        let b = *self.bytes.get(self.at)?;
        self.at += 1;
        Some(b)
    }

    fn take(&mut self, n: usize) -> Option<&[u8]> {
        let slice = self.bytes.get(self.at..self.at + n)?;
        self.at += n;
        Some(slice)
    }

    /// A length: one byte under 254, else 254 and a u16, or 255 and a u32.
    fn size(&mut self) -> Option<usize> {
        Some(match self.byte()? {
            254 => u16::from_le_bytes(self.take(2)?.try_into().ok()?) as usize,
            255 => u32::from_le_bytes(self.take(4)?.try_into().ok()?) as usize,
            n => n as usize,
        })
    }

    fn value(&mut self) -> Option<Value> {
        Some(match self.byte()? {
            0..=2 => Value::Other,
            3 => {
                self.take(4)?;
                Value::Other
            }
            4 => {
                self.take(8)?;
                Value::Other
            }
            7 => {
                let n = self.size()?;
                Value::String(String::from_utf8(self.take(n)?.to_vec()).ok()?)
            }
            13 => {
                let n = self.size()?;
                let mut entries = Vec::with_capacity(n);
                for _ in 0..n {
                    entries.push((self.value()?, self.value()?));
                }
                Value::Map(entries)
            }
            // Doubles, lists and typed data are not on this channel.
            _ => return None,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn string(s: &str) -> Vec<u8> {
        let mut out = vec![7, s.len() as u8];
        out.extend_from_slice(s.as_bytes());
        out
    }

    /// `activateSystemCursor({device: 0, kind: kind})`, as Flutter encodes it.
    fn activate(kind: &str) -> Vec<u8> {
        let mut out = string("activateSystemCursor");
        out.extend([13, 2]);
        out.extend(string("device"));
        out.extend([3, 0, 0, 0, 0]);
        out.extend(string("kind"));
        out.extend(string(kind));
        out
    }

    #[test]
    fn the_shell_asks_for_a_cursor_by_name() {
        assert_eq!(
            shell_cursor(&activate("resizeLeft")),
            Some(Some(CursorIcon::WResize))
        );
        assert_eq!(
            shell_cursor(&activate("click")),
            Some(Some(CursorIcon::Pointer))
        );
        assert_eq!(shell_cursor(&activate("none")), Some(None));
        assert_eq!(shell_cursor(&string("somethingElse")), None);
        assert_eq!(shell_cursor(&[7, 200]), None);
    }
}
