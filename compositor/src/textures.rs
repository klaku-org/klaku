//! Uploading client pixels into GL textures the engine can composite.
//!
//! Everything here runs on the engine's raster thread, inside the external
//! texture callback, with the GL context already current. That's the only place
//! GL may be used, so it's the only place that uses it.

use log::{debug, warn};
use std::collections::HashMap;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use smithay::backend::egl::EGLDisplay;

use crate::gl::Gl;
use crate::surfaces::{Content, SharedRegistry};

const GL_TEXTURE_2D: u32 = 0x0DE1;
const GL_RGBA: u32 = 0x1908;
const GL_RGBA8: u32 = 0x8058;
const GL_UNSIGNED_BYTE: u32 = 0x1401;
const GL_TEXTURE_MIN_FILTER: u32 = 0x2801;
const GL_TEXTURE_MAG_FILTER: u32 = 0x2800;
const GL_TEXTURE_WRAP_S: u32 = 0x2802;
const GL_TEXTURE_WRAP_T: u32 = 0x2803;
const GL_LINEAR: i32 = 0x2601;
const GL_CLAMP_TO_EDGE: i32 = 0x812F;
const GL_UNPACK_ALIGNMENT: u32 = 0x0CF5;

/// `glEGLImageTargetTexture2DOES`, resolved at runtime: it is an extension
/// entry point and is not in libGLESv2's link table.
type ImageTargetTexture2D = unsafe extern "C" fn(target: u32, image: *const std::ffi::c_void);

/// `eglDestroyImage`. Smithay creates images but has no destructor, so the
/// core EGL 1.5 entry point is resolved directly. Leaking these would leak the
/// client's GPU memory, one buffer per committed frame.
type DestroyImage =
    unsafe extern "C" fn(display: *const std::ffi::c_void, image: *const std::ffi::c_void) -> u32;

#[link(name = "GLESv2")]
extern "C" {
    fn glGenTextures(n: i32, textures: *mut u32);
    fn glDeleteTextures(n: i32, textures: *const u32);
    fn glBindTexture(target: u32, texture: u32);
    fn glTexParameteri(target: u32, pname: u32, param: i32);
    fn glPixelStorei(pname: u32, param: i32);
    fn glTexImage2D(
        target: u32,
        level: i32,
        internalformat: i32,
        width: i32,
        height: i32,
        border: i32,
        format: u32,
        type_: u32,
        pixels: *const std::ffi::c_void,
    );
}

/// Counts pixel uploads, so the client -> GL -> Flutter path can be verified
/// rather than inferred from frame counts.
pub static UPLOADS: AtomicU64 = AtomicU64::new(0);

struct Entry {
    name: u32,
    width: i32,
    height: i32,
    generation: u64,
    /// Kept so it can be destroyed when the next dmabuf replaces it.
    image: Option<*const std::ffi::c_void>,
}

#[derive(Default)]
pub struct TextureManager {
    entries: HashMap<i64, Entry>,
}

impl TextureManager {
    /// Returns the GL texture name for `texture_id`, uploading fresh pixels if
    /// the client has committed since the last call.
    ///
    /// Must be called with a current GL context.
    fn texture_for(
        &mut self,
        texture_id: i64,
        registry: &SharedRegistry,
        egl_display: &EGLDisplay,
        raw_display: *const std::ffi::c_void,
        image_target_texture: ImageTargetTexture2D,
        destroy_image: DestroyImage,
    ) -> Option<(u32, i32, i32)> {
        let reg = registry.lock().ok()?;
        let window = reg.by_texture(texture_id)?;
        if window.content.is_none() {
            return None;
        }

        let entry = self.entries.entry(texture_id).or_insert_with(|| {
            let mut name = 0u32;
            // SAFETY: called with the GL context current (see above); `name`
            // is the one texture asked for.
            unsafe {
                glGenTextures(1, &mut name);
                glBindTexture(GL_TEXTURE_2D, name);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
                glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
            }
            Entry {
                name,
                width: 0,
                height: 0,
                generation: 0,
                image: None,
            }
        });

        if entry.generation != window.generation {
            let first_for_texture = entry.generation == 0;
            match &window.content {
                // SAFETY: the context is current, and `pixels` holds
                // width * height RGBA texels: `copy_shm` made it so, and the
                // registry sets the size and the content together.
                Content::Shm(pixels) => unsafe {
                    glBindTexture(GL_TEXTURE_2D, entry.name);
                    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
                    // Reallocating rather than glTexSubImage2D: this whole path
                    // is the fallback for software clients, not the hot one.
                    glTexImage2D(
                        GL_TEXTURE_2D,
                        0,
                        GL_RGBA as i32,
                        window.width,
                        window.height,
                        0,
                        GL_RGBA,
                        GL_UNSIGNED_BYTE,
                        pixels.as_ptr() as *const std::ffi::c_void,
                    );
                },
                Content::Dma(dmabuf) => {
                    // No copy: the client's GPU buffer is wrapped as an
                    // EGLImage and the texture just points at it.
                    let image = match egl_display.create_image_from_dmabuf(dmabuf) {
                        Ok(image) => image,
                        Err(e) => {
                            warn!("dmabuf import failed: {e}");
                            return None;
                        }
                    };
                    // SAFETY: the context is current, `image` was just made
                    // on its display, and the function pointer was resolved
                    // for this name in `RenderContext::new`.
                    unsafe {
                        glBindTexture(GL_TEXTURE_2D, entry.name);
                        (image_target_texture)(GL_TEXTURE_2D, image);
                    }
                    if let Some(old) = entry.image.replace(image) {
                        // SAFETY: `old` was made on this display, and the
                        // texture no longer points at it.
                        unsafe { (destroy_image)(raw_display, old) };
                    }
                }
                Content::None => return None,
            }

            entry.width = window.width;
            entry.height = window.height;
            entry.generation = window.generation;

            let n = UPLOADS.fetch_add(1, Ordering::Relaxed) + 1;
            if first_for_texture || n.is_multiple_of(60) {
                let kind = match &window.content {
                    Content::Dma(_) => "dmabuf",
                    Content::Shm(_) => "shm",
                    Content::None => "none",
                };
                debug!(
                    "upload {n} ({kind}): texture {texture_id} <- {}x{} (gen {})",
                    window.width, window.height, window.generation
                );
            }
        }

        Some((entry.name, entry.width, entry.height))
    }
}

impl Drop for TextureManager {
    fn drop(&mut self) {
        for entry in self.entries.values() {
            // SAFETY: each name came from glGenTextures and is deleted once;
            // with no context current, as after the engine stops, GL ignores
            // the call.
            unsafe { glDeleteTextures(1, &entry.name) };
        }
    }
}

/// What every engine callback receives as `user_data`.
pub struct RenderContext {
    pub registry: SharedRegistry,
    textures: Mutex<TextureManager>,
    /// Smithay's wrapper around the same EGL display `gl` uses, purely for its
    /// dmabuf import helper.
    egl_display: EGLDisplay,
    image_target_texture: ImageTargetTexture2D,
    destroy_image: DestroyImage,
    /// Declared last, so it's dropped after the textures and the display
    /// wrapper that depend on it.
    pub gl: Arc<Gl>,
}

// SAFETY: the EGL display, the images and the resolved function pointers
// are used only on the raster thread, inside callbacks the engine
// serialises, and the texture table is behind a mutex.
unsafe impl Send for RenderContext {}
// SAFETY: as for Send.
unsafe impl Sync for RenderContext {}

impl RenderContext {
    pub fn new(gl: Arc<Gl>, registry: SharedRegistry) -> Result<Self, String> {
        // Wrapping the existing display rather than creating one: the imported
        // images have to live in the same EGL display as the context that
        // samples them.
        // SAFETY: the display and config are `gl`'s, which this context
        // holds and drops after the wrapper.
        let egl_display = unsafe { EGLDisplay::from_raw(gl.raw_display(), gl.raw_config()) }
            .map_err(|e| format!("EGLDisplay::from_raw: {e}"))?;

        let proc = gl.proc_address("glEGLImageTargetTexture2DOES");
        if proc.is_null() {
            return Err("glEGLImageTargetTexture2DOES missing — no OES_EGL_image".into());
        }
        // SAFETY: non-null, and resolved for this name, whose signature
        // `ImageTargetTexture2D` is.
        let image_target_texture: ImageTargetTexture2D = unsafe { std::mem::transmute(proc) };

        let proc = gl.proc_address("eglDestroyImage");
        if proc.is_null() {
            return Err("eglDestroyImage missing".into());
        }
        // SAFETY: non-null, and resolved for this name, whose signature
        // `DestroyImage` is.
        let destroy_image: DestroyImage = unsafe { std::mem::transmute(proc) };

        Ok(RenderContext {
            gl,
            registry,
            textures: Mutex::new(TextureManager::default()),
            egl_display,
            image_target_texture,
            destroy_image,
        })
    }

    pub fn texture_for(&self, texture_id: i64) -> Option<(u32, i32, i32)> {
        self.textures.lock().ok()?.texture_for(
            texture_id,
            &self.registry,
            &self.egl_display,
            self.gl.raw_display(),
            self.image_target_texture,
            self.destroy_image,
        )
    }
}

pub const TEXTURE_TARGET_2D: u32 = GL_TEXTURE_2D;
pub const TEXTURE_FORMAT_RGBA8: u32 = GL_RGBA8;
