//! EGL context creation and the surface the engine renders into.
//!
//! The engine calls `make_current` / `present` on **its own raster thread**,
//! never on the thread that built this. So the context is created here and
//! deliberately left not-current: the first thread to bind it is the engine's.
//! Making it current on the main thread would make every engine call fail with
//! EGL_BAD_ACCESS.

use std::ffi::c_void;
use std::sync::Once;

use khronos_egl as egl;
use raw_window_handle::{RawDisplayHandle, RawWindowHandle};

const PLATFORM_WAYLAND_KHR: egl::Enum = 0x31D8;
const PLATFORM_X11_KHR: egl::Enum = 0x31D5;

#[link(name = "wayland-egl")]
extern "C" {
    fn wl_egl_window_create(surface: *mut c_void, width: i32, height: i32) -> *mut c_void;
    fn wl_egl_window_resize(egl_window: *mut c_void, width: i32, height: i32, dx: i32, dy: i32);
    fn wl_egl_window_destroy(egl_window: *mut c_void);
}

pub struct Gl {
    egl: egl::Instance<egl::Static>,
    display: egl::Display,
    surface: egl::Surface,
    context: egl::Context,
    config: egl::Config,
    /// Shares objects with `context`. The engine binds this on a second thread
    /// to upload textures while the raster thread draws; without it the engine
    /// warns and falls back to synchronous uploads on the raster thread.
    resource_context: egl::Context,
    /// Guards the one-shot swap interval, which cannot be set until a context
    /// is current.
    swap_interval: Once,
    /// Only set on Wayland; X11 draws into the window id directly.
    wl_window: *mut c_void,
}

// The whole point: these handles are handed to engine callbacks that run on
// the raster thread. EGL objects are usable from any thread provided the
// context is current on at most one at a time, which the engine guarantees by
// pairing make_current with clear_current.
unsafe impl Send for Gl {}
unsafe impl Sync for Gl {}

impl Gl {
    pub fn new(
        display_handle: RawDisplayHandle,
        window_handle: RawWindowHandle,
        width: i32,
        height: i32,
    ) -> Result<Self, String> {
        let egl = egl::Instance::new(egl::Static);

        let (platform, native_display) = match display_handle {
            RawDisplayHandle::Wayland(h) => (PLATFORM_WAYLAND_KHR, h.display.as_ptr()),
            RawDisplayHandle::Xlib(h) => (
                PLATFORM_X11_KHR,
                h.display
                    .map(|d| d.as_ptr())
                    .unwrap_or(std::ptr::null_mut()),
            ),
            other => return Err(format!("unsupported display handle: {other:?}")),
        };

        let display = unsafe {
            egl.get_platform_display(platform, native_display, &[egl::ATTRIB_NONE])
                .map_err(|e| format!("eglGetPlatformDisplay: {e}"))?
        };

        let (major, minor) = egl
            .initialize(display)
            .map_err(|e| format!("eglInitialize: {e}"))?;
        eprintln!("[gl] EGL {major}.{minor}");

        egl.bind_api(egl::OPENGL_ES_API)
            .map_err(|e| format!("eglBindAPI: {e}"))?;

        // Alpha is requested because a compositor eventually blends client
        // surfaces against shell chrome.
        let config_attribs = [
            egl::SURFACE_TYPE,
            egl::WINDOW_BIT,
            egl::RENDERABLE_TYPE,
            egl::OPENGL_ES2_BIT,
            egl::RED_SIZE,
            8,
            egl::GREEN_SIZE,
            8,
            egl::BLUE_SIZE,
            8,
            egl::ALPHA_SIZE,
            8,
            egl::NONE,
        ];
        let config = egl
            .choose_first_config(display, &config_attribs)
            .map_err(|e| format!("eglChooseConfig: {e}"))?
            .ok_or("no EGL config matched")?;

        let context_attribs = [egl::CONTEXT_CLIENT_VERSION, 3, egl::NONE];
        let context = egl
            .create_context(display, config, None, &context_attribs)
            .map_err(|e| format!("eglCreateContext: {e}"))?;

        // Surfaceless: bound with EGL_NO_SURFACE, which every Mesa driver
        // supports via EGL_KHR_surfaceless_context.
        let resource_context = egl
            .create_context(display, config, Some(context), &context_attribs)
            .map_err(|e| format!("eglCreateContext (resource): {e}"))?;

        let (native_window, wl_window) = match window_handle {
            RawWindowHandle::Wayland(h) => {
                let w = unsafe { wl_egl_window_create(h.surface.as_ptr(), width, height) };
                if w.is_null() {
                    return Err("wl_egl_window_create returned null".into());
                }
                (w, w)
            }
            RawWindowHandle::Xlib(h) => (h.window as *mut c_void, std::ptr::null_mut()),
            other => return Err(format!("unsupported window handle: {other:?}")),
        };

        let surface = unsafe {
            egl.create_window_surface(display, config, native_window, None)
                .map_err(|e| format!("eglCreateWindowSurface: {e}"))?
        };

        Ok(Gl {
            egl,
            display,
            surface,
            context,
            config,
            resource_context,
            swap_interval: Once::new(),
            wl_window,
        })
    }

    pub fn make_current(&self) -> bool {
        let ok = self
            .egl
            .make_current(
                self.display,
                Some(self.surface),
                Some(self.surface),
                Some(self.context),
            )
            .is_ok();

        // Deferred to here because eglSwapInterval needs a current context, and
        // this is the first moment on the raster thread that there is one.
        if ok {
            self.swap_interval.call_once(|| {
                if self.egl.swap_interval(self.display, 0).is_err() {
                    eprintln!("[gl] could not disable vsync; presents will block on the host");
                } else {
                    eprintln!("[gl] swap interval 0");
                }
            });
        }
        ok
    }

    pub fn make_resource_current(&self) -> bool {
        self.egl
            .make_current(self.display, None, None, Some(self.resource_context))
            .is_ok()
    }

    pub fn clear_current(&self) -> bool {
        self.egl
            .make_current(self.display, None, None, None)
            .is_ok()
    }

    /// Called by the engine on its raster thread once a frame is drawn.
    ///
    /// Must return promptly. At the default swap interval of 1 this blocks
    /// until the host compositor's next frame callback, and a host that stops
    /// sending them — because our window is occluded — parks the engine's
    /// whole raster pipeline indefinitely. Pacing is the engine's job, not
    /// ours, so the interval is set to 0 in [`Self::make_current`].
    pub fn present(&self) -> bool {
        self.egl.swap_buffers(self.display, self.surface).is_ok()
    }

    /// Raw handles for smithay's EGLDisplay wrapper, which needs the same
    /// display the render context lives in.
    pub fn raw_display(&self) -> *const c_void {
        self.display.as_ptr()
    }

    pub fn raw_config(&self) -> *const c_void {
        self.config.as_ptr()
    }

    pub fn proc_address(&self, name: &str) -> *mut c_void {
        match self.egl.get_proc_address(name) {
            Some(f) => f as *mut c_void,
            None => std::ptr::null_mut(),
        }
    }

    /// Wayland surfaces have to be told their new size; X11 tracks the window.
    pub fn resize(&self, width: i32, height: i32) {
        if !self.wl_window.is_null() {
            unsafe { wl_egl_window_resize(self.wl_window, width, height, 0, 0) };
        }
    }
}

impl Drop for Gl {
    fn drop(&mut self) {
        let _ = self.egl.destroy_surface(self.display, self.surface);
        let _ = self.egl.destroy_context(self.display, self.context);
        let _ = self
            .egl
            .destroy_context(self.display, self.resource_context);
        if !self.wl_window.is_null() {
            unsafe { wl_egl_window_destroy(self.wl_window) };
        }
        let _ = self.egl.terminate(self.display);
    }
}
