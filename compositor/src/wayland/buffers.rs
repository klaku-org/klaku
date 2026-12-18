//! Turning a committed `wl_buffer` into something the raster thread can use.

use std::time::{SystemTime, UNIX_EPOCH};

use smithay::backend::allocator::Buffer as _;
use smithay::reexports::wayland_server::protocol::wl_shm;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;
use smithay::utils::{Logical, Rectangle};
use smithay::wayland::compositor::{with_states, BufferAssignment, SurfaceAttributes};
use smithay::wayland::shell::xdg::SurfaceCachedState;
use smithay::wayland::dmabuf::get_dmabuf;
use smithay::wayland::shm::with_buffer_contents;

use crate::surfaces::Content;

pub struct Committed {
    pub width: i32,
    pub height: i32,
    pub content: Content,
    /// The window's visible bounds within the buffer.
    ///
    /// Clients that draw their own decorations also draw their drop shadow
    /// into the buffer, then use `set_window_geometry` to say which part is
    /// actually the window. Ignoring it frames the shadow instead of the
    /// window, leaving a transparent moat around every GTK app.
    pub crop: Option<Rectangle<i32, Logical>>,
}

/// Reads the pending buffer, converts it, and releases the client to draw
/// again. Returns `None` when the commit carried no new buffer.
pub fn take_committed(surface: &WlSurface) -> Option<Committed> {
    with_states(surface, |states| {
        let crop = states
            .cached_state
            .get::<SurfaceCachedState>()
            .current()
            .geometry;

        let mut attrs = states.cached_state.get::<SurfaceAttributes>();
        let attrs = attrs.current();

        let buffer = match &attrs.buffer {
            Some(BufferAssignment::NewBuffer(buf)) => buf.clone(),
            _ => return None,
        };

        // dmabuf first: it is the zero-copy path, and clients that can use it
        // do. Falling through to shm keeps software clients working.
        let (committed, release_now) = if let Ok(dmabuf) = get_dmabuf(&buffer) {
            let size = dmabuf.size();
            (
                Some(Committed {
                    width: size.w,
                    height: size.h,
                    content: Content::Dma(dmabuf.clone()),
                    crop,
                }),
                false,
            )
        } else {
            (copy_shm(&buffer, crop), true)
        };

        // shm content has been copied out, so the client may reuse the buffer
        // immediately. A dmabuf is still referenced by the texture and is
        // released when the next one replaces it.
        if committed.is_some() && release_now {
            buffer.release();
        }

        // Let the client draw its next frame. Without this, apps render once
        // and then wait forever.
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_millis() as u32)
            .unwrap_or(0);
        for callback in attrs.frame_callbacks.drain(..) {
            callback.done(now);
        }

        committed
    })
}

fn copy_shm(
    buffer: &smithay::reexports::wayland_server::protocol::wl_buffer::WlBuffer,
    crop: Option<Rectangle<i32, Logical>>,
) -> Option<Committed> {
    with_buffer_contents(buffer, |pool, pool_len, data| {
        let width = data.width;
        let height = data.height;
        let stride = data.stride as usize;
        // The pointer is to the start of the client's whole pool, which may
        // hold several buffers: this one starts at its offset. A client that
        // keeps more than one buffer in a pool would otherwise be read from
        // another buffer, or from memory nothing has drawn in.
        let offset = data.offset as usize;
        if width <= 0 || height <= 0 || offset + stride * height as usize > pool_len || stride < width as usize * 4 {
            return None;
        }
        let ptr = unsafe { pool.add(offset) };
        let mut rgba = vec![0u8; (width * height * 4) as usize];
        // XRGB's fourth byte is padding, whatever it holds (often 0): an
        // opaque window read as alpha would be drawn see-through.
        let opaque = data.format == wl_shm::Format::Xrgb8888;

        // shm gives ARGB8888/XRGB8888, which on a little-endian machine is
        // B,G,R,A in memory. Swizzle on the CPU rather than relying on
        // GL_BGRA_EXT being present.
        for y in 0..height as usize {
            let row = unsafe { std::slice::from_raw_parts(ptr.add(y * stride), stride) };
            for x in 0..width as usize {
                let src = x * 4;
                let dst = (y * width as usize + x) * 4;
                rgba[dst] = row[src + 2];
                rgba[dst + 1] = row[src + 1];
                rgba[dst + 2] = row[src];
                rgba[dst + 3] = if opaque { 0xff } else { row[src + 3] };
            }
        }

        Some(Committed {
            width,
            height,
            content: Content::Shm(rgba),
            crop,
        })
    })
    .ok()
    .flatten()
}
