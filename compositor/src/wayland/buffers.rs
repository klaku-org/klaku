//! Turning a committed `wl_buffer` into something the raster thread can use.

use std::time::{SystemTime, UNIX_EPOCH};

use smithay::backend::allocator::Buffer as _;
use smithay::reexports::wayland_server::protocol::wl_buffer::WlBuffer;
use smithay::reexports::wayland_server::protocol::wl_shm;
use smithay::reexports::wayland_server::protocol::wl_surface::WlSurface;
use smithay::utils::{Logical, Rectangle};
use smithay::wayland::compositor::{with_states, BufferAssignment, SurfaceAttributes};
use smithay::wayland::dmabuf::get_dmabuf;
use smithay::wayland::shell::xdg::SurfaceCachedState;
use smithay::wayland::shm::with_buffer_contents;

use crate::surfaces::Content;

pub struct Committed {
    /// The client's buffer, held until a newer one replaces it.
    pub buffer: WlBuffer,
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

/// Reads the pending buffer, converts it, and lets the client draw its next
/// frame. Returns `None` when the commit carried no new buffer. The buffer
/// itself is the caller's to hold and release ([`Committed::buffer`]).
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
        let committed = if let Ok(dmabuf) = get_dmabuf(&buffer) {
            let size = dmabuf.size();
            Some(Committed {
                buffer: buffer.clone(),
                width: size.w,
                height: size.h,
                content: Content::Dma(dmabuf.clone()),
                crop,
            })
        } else {
            copy_shm(&buffer, crop)
        };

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

fn copy_shm(buffer: &WlBuffer, crop: Option<Rectangle<i32, Logical>>) -> Option<Committed> {
    with_buffer_contents(buffer, |pool, pool_len, data| {
        // SAFETY: Smithay maps the client's pool and hands over its start and
        // length, valid for this call. The client may write to it while it is
        // read, as shared memory always allows; a torn frame is the most that
        // costs.
        let pool = unsafe { std::slice::from_raw_parts(pool, pool_len) };
        // XRGB's fourth byte is padding, whatever it holds (often 0): an
        // opaque window read as alpha would be drawn see-through.
        let opaque = data.format == wl_shm::Format::Xrgb8888;
        let rgba = shm_to_rgba(
            pool,
            data.width,
            data.height,
            data.stride,
            data.offset,
            opaque,
        )?;
        Some(Committed {
            buffer: buffer.clone(),
            width: data.width,
            height: data.height,
            content: Content::Shm(rgba),
            crop,
        })
    })
    .ok()
    .flatten()
}

/// Converts a buffer of `width` × `height` ARGB8888 pixels, `stride` bytes per
/// row, starting `offset` bytes into `pool`, to RGBA. Returns `None` if the
/// buffer doesn't fit in the pool or its sizes are invalid: every size is
/// client-controlled, so each sum is checked, and an overflow rejects the
/// buffer instead of reading out of bounds.
///
/// A pool can hold several buffers, so this one is read from its offset.
/// Reading from the start, a client keeping two buffers in one pool would show
/// the other one, or memory nothing has drawn in.
fn shm_to_rgba(
    pool: &[u8],
    width: i32,
    height: i32,
    stride: i32,
    offset: i32,
    opaque: bool,
) -> Option<Vec<u8>> {
    let width = usize::try_from(width).ok().filter(|&w| w > 0)?;
    let height = usize::try_from(height).ok().filter(|&h| h > 0)?;
    let stride = usize::try_from(stride).ok()?;
    let offset = usize::try_from(offset).ok()?;
    let row_bytes = width.checked_mul(4)?;
    if stride < row_bytes {
        return None;
    }
    let end = stride.checked_mul(height)?.checked_add(offset)?;
    let pixels = pool.get(offset..end)?;

    // shm gives ARGB8888/XRGB8888, which on a little-endian machine is
    // B,G,R,A in memory. Swizzled on the CPU rather than relying on
    // GL_BGRA_EXT being present.
    let mut rgba = Vec::with_capacity(row_bytes.checked_mul(height)?);
    for row in pixels.chunks_exact(stride) {
        let (pixels, _) = row[..row_bytes].as_chunks::<4>();
        for &[b, g, r, a] in pixels {
            rgba.extend_from_slice(&[r, g, b, if opaque { 0xff } else { a }]);
        }
    }
    Some(rgba)
}

#[cfg(test)]
mod tests {
    use super::shm_to_rgba;

    /// One pixel, stored as B, G, R, A.
    const PIXEL: [u8; 4] = [1, 2, 3, 4];

    #[test]
    fn swizzles_to_rgba() {
        assert_eq!(
            shm_to_rgba(&PIXEL, 1, 1, 4, 0, false),
            Some(vec![3, 2, 1, 4])
        );
    }

    #[test]
    fn xrgb_is_opaque_whatever_its_padding() {
        assert_eq!(
            shm_to_rgba(&PIXEL, 1, 1, 4, 0, true),
            Some(vec![3, 2, 1, 0xff])
        );
    }

    #[test]
    fn reads_from_its_offset_and_skips_row_padding() {
        // Two rows of one pixel, each padded to 8 bytes, after 4 bytes of
        // another buffer.
        let pool = [9, 9, 9, 9, 1, 2, 3, 4, 0, 0, 0, 0, 5, 6, 7, 8, 0, 0, 0, 0];
        assert_eq!(
            shm_to_rgba(&pool, 1, 2, 8, 4, false),
            Some(vec![3, 2, 1, 4, 7, 6, 5, 8])
        );
    }

    #[test]
    fn refuses_a_buffer_past_the_pool() {
        assert_eq!(shm_to_rgba(&PIXEL, 1, 2, 4, 0, false), None);
        assert_eq!(shm_to_rgba(&PIXEL, 1, 1, 4, 1, false), None);
    }

    #[test]
    fn refuses_sizes_that_make_no_sense() {
        assert_eq!(shm_to_rgba(&PIXEL, 0, 1, 4, 0, false), None);
        assert_eq!(shm_to_rgba(&PIXEL, -1, 1, 4, 0, false), None);
        // A stride narrower than a row.
        assert_eq!(shm_to_rgba(&PIXEL, 2, 1, 4, 0, false), None);
    }

    #[test]
    fn refuses_a_negative_stride_or_offset() {
        // Cast with `as`, -4 is a usize near its top, and stride * height
        // wraps round to a small number that passes a bounds check.
        assert_eq!(shm_to_rgba(&PIXEL, 1, 1, -4, 0, false), None);
        assert_eq!(shm_to_rgba(&PIXEL, 1, 4, -4, 0, false), None);
        assert_eq!(shm_to_rgba(&PIXEL, 1, 1, 4, -1, false), None);
    }

    #[test]
    fn refuses_the_largest_sizes() {
        let huge = i32::MAX;
        assert_eq!(shm_to_rgba(&PIXEL, 1, huge, huge, huge, false), None);
    }
}
