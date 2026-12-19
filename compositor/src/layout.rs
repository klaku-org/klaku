//! Where the shell reports each client's content is on screen.
//!
//! Written by the engine's platform thread when the shell publishes, and read
//! by the winit thread on every pointer event. It's small, rarely written and
//! often read, so a mutex is the right tool.

use std::sync::{Arc, Mutex};

use crate::channels::{ContentRect, LayoutMessage};

#[derive(Default)]
pub struct Layout {
    /// Bottom to top, in the shell's stacking order.
    windows: Vec<ContentRect>,
    focused: Option<i64>,
}

impl Layout {
    /// The topmost window containing the point, if any.
    pub fn hit(&self, x: f64, y: f64) -> Option<ContentRect> {
        self.windows
            .iter()
            .rev()
            .find(|rect| rect.contains(x, y))
            .copied()
    }

    pub fn focused(&self) -> Option<i64> {
        self.focused
    }
}

#[derive(Clone, Default)]
pub struct SharedLayout(Arc<Mutex<Layout>>);

impl SharedLayout {
    pub fn apply(&self, message: LayoutMessage) {
        if let Ok(mut layout) = self.0.lock() {
            layout.windows = message.windows;
            layout.focused = message.focused;
        }
    }

    pub fn hit(&self, x: f64, y: f64) -> Option<ContentRect> {
        self.0.lock().ok().and_then(|l| l.hit(x, y))
    }

    pub fn focused(&self) -> Option<i64> {
        self.0.lock().ok().and_then(|l| l.focused())
    }
}
