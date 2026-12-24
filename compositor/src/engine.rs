//! A thin, mostly safe wrapper over the Flutter embedder API.

use log::debug;
use std::ffi::{c_void, CString};
use std::path::Path;
use std::sync::atomic::{AtomicPtr, AtomicU64, Ordering};
use std::sync::Arc;

use crate::embedder as ffi;
use crate::tasks::{post_task, runs_task_on_current_thread, TaskQueue};
use crate::textures::{RenderContext, TEXTURE_FORMAT_RGBA8, TEXTURE_TARGET_2D};

/// Called on the engine's platform thread when the shell sends a message on a
/// channel. Returns the reply, or `None` for "not implemented".
pub type PlatformMessageHandler = Box<dyn Fn(&str, &[u8]) -> Option<Vec<u8>> + Send + Sync>;

pub struct Engine {
    handle: ffi::FlutterEngine,
    /// Kept alive for as long as the engine may call back into it.
    _ctx: Arc<RenderContext>,
    /// Deliberately leaked: the engine holds a raw pointer to it for the life
    /// of the process, and freeing it would require proving no callback is in
    /// flight.
    _messages: &'static MessageContext,
}

/// Every engine callback receives the same `user_data`, so the render context
/// and the message handler travel together.
struct MessageContext {
    handler: PlatformMessageHandler,
    render: Arc<RenderContext>,
    /// Filled in once `FlutterEngineRun` returns, so replies can be sent from
    /// the message callback. Null until then; the engine does not deliver
    /// messages before it exists.
    engine: AtomicPtr<std::ffi::c_void>,
}

unsafe extern "C" fn on_platform_message(
    message: *const ffi::FlutterPlatformMessage,
    user_data: *mut c_void,
) {
    // SAFETY: see `messages`.
    let ctx = unsafe { messages(user_data) };
    // SAFETY: the engine passes a message that is valid for this call; its
    // channel is a NUL-terminated string and its payload, when not null,
    // `message_size` bytes long.
    let (message, channel, payload) = unsafe {
        let message = &*message;
        let channel = std::ffi::CStr::from_ptr(message.channel).to_string_lossy();
        let payload = if message.message.is_null() {
            &[][..]
        } else {
            std::slice::from_raw_parts(message.message, message.message_size)
        };
        (message, channel, payload)
    };

    let reply = (ctx.handler)(&channel, payload);

    // Every message with a response handle must be answered, including ones we
    // do not implement. Flutter's own channels -- mousecursor, platform,
    // textinput -- come through here, and a Dart future that never completes
    // is a hang with no error attached to it. An empty reply is the documented
    // way to say "not implemented".
    if !message.response_handle.is_null() {
        let engine = ctx.engine.load(Ordering::Acquire);
        if !engine.is_null() {
            let reply = reply.unwrap_or_default();
            // SAFETY: `engine` is the running engine's handle, stored once
            // `FlutterEngineRun` returned; the response handle is answered
            // once, here, and the engine copies the reply before returning.
            unsafe {
                ffi::FlutterEngineSendPlatformMessageResponse(
                    engine as ffi::FlutterEngine,
                    message.response_handle,
                    if reply.is_empty() {
                        std::ptr::null()
                    } else {
                        reply.as_ptr()
                    },
                    reply.len(),
                );
            }
        }
    }
}

// SAFETY: the handle is an opaque pointer the embedder API lets any thread
// call into, and only through entry points it documents as thread-safe;
// everything else `Engine` holds is Send + Sync.
unsafe impl Send for Engine {}

unsafe extern "C" fn make_current(user_data: *mut c_void) -> bool {
    // SAFETY: see `ctx`.
    unsafe { ctx(user_data) }.gl.make_current()
}

unsafe extern "C" fn clear_current(user_data: *mut c_void) -> bool {
    // SAFETY: see `ctx`.
    unsafe { ctx(user_data) }.gl.clear_current()
}

unsafe extern "C" fn make_resource_current(user_data: *mut c_void) -> bool {
    // SAFETY: see `ctx`.
    unsafe { ctx(user_data) }.gl.make_resource_current()
}

/// Counts presented frames so a run can be verified as actually rendering,
/// rather than merely starting without error.
pub static FRAMES_PRESENTED: AtomicU64 = AtomicU64::new(0);

unsafe extern "C" fn present(user_data: *mut c_void) -> bool {
    crate::frame_debug::count(&crate::frame_debug::PRESENTS);
    // SAFETY: see `ctx`.
    let ok = unsafe { ctx(user_data) }.gl.present();
    let n = FRAMES_PRESENTED.fetch_add(1, Ordering::Relaxed) + 1;
    if n == 1 || n.is_multiple_of(120) {
        debug!("presented frame {n} (swap ok: {ok})");
    }
    ok
}

/// Flutter renders into the default framebuffer.
unsafe extern "C" fn fbo_callback(_user_data: *mut c_void) -> u32 {
    0
}

unsafe extern "C" fn gl_proc_resolver(
    user_data: *mut c_void,
    name: *const std::os::raw::c_char,
) -> *mut c_void {
    // SAFETY: the engine passes a NUL-terminated name, valid for this call.
    let name = unsafe { std::ffi::CStr::from_ptr(name) }.to_string_lossy();
    // SAFETY: see `ctx`.
    unsafe { ctx(user_data) }.gl.proc_address(&name)
}

/// Called on the raster thread when Flutter paints a `Texture` widget. The GL
/// context is already current here.
unsafe extern "C" fn external_texture_frame(
    user_data: *mut c_void,
    texture_id: i64,
    _width: usize,
    _height: usize,
    texture_out: *mut ffi::FlutterOpenGLTexture,
) -> bool {
    crate::frame_debug::count(&crate::frame_debug::TEXTURE_CALLBACKS);
    // SAFETY: see `ctx`.
    let Some((name, w, h)) = unsafe { ctx(user_data) }.texture_for(texture_id) else {
        return false;
    };

    // SAFETY: the engine passes a texture for this call to fill in.
    unsafe {
        *texture_out = ffi::FlutterOpenGLTexture {
            target: TEXTURE_TARGET_2D,
            name,
            format: TEXTURE_FORMAT_RGBA8,
            width: w as usize,
            height: h as usize,
            ..Default::default()
        };
    }
    true
}

/// The context every engine callback is handed back as its `user_data`.
///
/// # Safety
///
/// `user_data` must be what `Engine::run` gave `FlutterEngineRun`: a
/// `MessageContext` leaked for the life of the process.
unsafe fn messages(user_data: *mut c_void) -> &'static MessageContext {
    // SAFETY: the caller's contract.
    unsafe { &*(user_data as *const MessageContext) }
}

/// The render context of a callback's `user_data`.
///
/// # Safety
///
/// As for [`messages`].
unsafe fn ctx(user_data: *mut c_void) -> &'static RenderContext {
    // SAFETY: the caller's contract.
    &unsafe { messages(user_data) }.render
}

impl Engine {
    /// `assets` is a `flutter_assets` directory (`flutter build bundle`).
    pub fn run(
        ctx: Arc<RenderContext>,
        assets: &Path,
        icu: &Path,
        tasks: Arc<TaskQueue>,
        on_message: impl Fn(&str, &[u8]) -> Option<Vec<u8>> + Send + Sync + 'static,
    ) -> Result<Self, String> {
        let assets_path = CString::new(assets.to_str().ok_or("bad assets path")?)
            .map_err(|_| "assets path had a NUL")?;
        let icu_path =
            CString::new(icu.to_str().ok_or("bad icu path")?).map_err(|_| "icu path had a NUL")?;

        let open_gl = ffi::FlutterOpenGLRendererConfig {
            struct_size: std::mem::size_of::<ffi::FlutterOpenGLRendererConfig>(),
            make_current: Some(make_current),
            clear_current: Some(clear_current),
            present: Some(present),
            fbo_callback: Some(fbo_callback),
            make_resource_current: Some(make_resource_current),
            gl_proc_resolver: Some(gl_proc_resolver),
            gl_external_texture_frame_callback: Some(external_texture_frame),
            ..Default::default()
        };

        let renderer_config = ffi::FlutterRendererConfig {
            type_: ffi::FlutterRendererType_kOpenGL,
            __bindgen_anon_1: ffi::FlutterRendererConfig__bindgen_ty_1 { open_gl },
        };

        let messages: &'static MessageContext = Box::leak(Box::new(MessageContext {
            handler: Box::new(on_message),
            render: Arc::clone(&ctx),
            engine: AtomicPtr::new(std::ptr::null_mut()),
        }));

        // Without this the engine posts platform tasks to the thread that
        // called FlutterEngineRun and assumes it will service them. That is
        // the winit thread, which is parked in the event loop, so platform
        // messages from Dart would queue forever.
        let tasks_ptr = Arc::into_raw(tasks) as *mut c_void;
        let platform_runner = Box::leak(Box::new(ffi::FlutterTaskRunnerDescription {
            struct_size: std::mem::size_of::<ffi::FlutterTaskRunnerDescription>(),
            user_data: tasks_ptr,
            runs_task_on_current_thread_callback: Some(runs_task_on_current_thread),
            post_task_callback: Some(post_task),
            identifier: 1,
            ..Default::default()
        }));
        let custom_task_runners = Box::leak(Box::new(ffi::FlutterCustomTaskRunners {
            struct_size: std::mem::size_of::<ffi::FlutterCustomTaskRunners>(),
            platform_task_runner: platform_runner,
            ..Default::default()
        }));

        // The engine's own switches, from KLAKU_ENGINE_ARGS: `klaku dev desktop`
        // puts the VM service on a known port there, so `flutter attach` can
        // hot-reload the shell. The first entry is taken as the program's
        // name and skipped, as a command line's is.
        let switches: Vec<CString> = std::iter::once("klaku-compositor".to_owned())
            .chain(
                std::env::var("KLAKU_ENGINE_ARGS")
                    .unwrap_or_default()
                    .split_whitespace()
                    .map(str::to_owned),
            )
            .filter_map(|s| CString::new(s).ok())
            .collect();
        // Leaked with the strings: the engine may read them for its lifetime.
        let switches: &'static [CString] = Box::leak(switches.into_boxed_slice());
        let argv: &'static [*const std::os::raw::c_char] = Box::leak(
            switches
                .iter()
                .map(|s| s.as_ptr())
                .collect::<Vec<_>>()
                .into_boxed_slice(),
        );

        let args = ffi::FlutterProjectArgs {
            struct_size: std::mem::size_of::<ffi::FlutterProjectArgs>(),
            assets_path: assets_path.as_ptr(),
            icu_data_path: icu_path.as_ptr(),
            command_line_argc: argv.len() as i32,
            command_line_argv: argv.as_ptr(),
            platform_message_callback: Some(on_platform_message),
            custom_task_runners,
            ..Default::default()
        };

        let mut handle: ffi::FlutterEngine = std::ptr::null_mut();
        // SAFETY: the configs and paths are read during the call; what the
        // engine keeps past it (the message context, the task runner and the
        // switches) is leaked above, for the life of the process.
        let result = unsafe {
            ffi::FlutterEngineRun(
                ffi::FLUTTER_ENGINE_VERSION as usize,
                &renderer_config,
                &args,
                messages as *const MessageContext as *mut c_void,
                &mut handle,
            )
        };

        if result != ffi::FlutterEngineResult_kSuccess {
            return Err(format!("FlutterEngineRun failed: {result:?}"));
        }

        messages
            .engine
            .store(handle as *mut std::ffi::c_void, Ordering::Release);

        Ok(Engine {
            handle,
            _ctx: ctx,
            _messages: messages,
        })
    }

    pub fn send_window_metrics(&self, width: usize, height: usize, pixel_ratio: f64) {
        let event = ffi::FlutterWindowMetricsEvent {
            struct_size: std::mem::size_of::<ffi::FlutterWindowMetricsEvent>(),
            width,
            height,
            pixel_ratio,
            ..Default::default()
        };
        // SAFETY: `self.handle` is the running engine's until `drop`, and the event is copied during the call.
        unsafe { ffi::FlutterEngineSendWindowMetricsEvent(self.handle, &event) };
    }

    pub fn send_pointer_event(
        &self,
        phase: ffi::FlutterPointerPhase,
        x: f64,
        y: f64,
        buttons: i64,
    ) {
        let event = ffi::FlutterPointerEvent {
            struct_size: std::mem::size_of::<ffi::FlutterPointerEvent>(),
            phase,
            timestamp: now_micros(),
            x,
            y,
            device_kind: ffi::FlutterPointerDeviceKind_kFlutterPointerDeviceKindMouse,
            buttons,
            ..Default::default()
        };
        // SAFETY: `self.handle` is the running engine's until `drop`; the one event is copied during the call.
        unsafe { ffi::FlutterEngineSendPointerEvent(self.handle, &event, 1) };
    }

    /// Sends a key event to the shell in the form Flutter's `HardwareKeyboard`
    /// expects: physical and logical ids, plus the typed character on key down.
    pub fn send_key_event(
        &self,
        kind: ffi::FlutterKeyEventType,
        physical: u64,
        logical: u64,
        character: Option<&str>,
    ) {
        let character = character.and_then(|c| CString::new(c).ok());
        let event = ffi::FlutterKeyEvent {
            struct_size: std::mem::size_of::<ffi::FlutterKeyEvent>(),
            timestamp: now_micros() as f64,
            type_: kind,
            physical,
            logical,
            character: character.as_ref().map_or(std::ptr::null(), |c| c.as_ptr()),
            synthesized: false,
            device_type: ffi::FlutterKeyEventDeviceType_kFlutterKeyEventDeviceTypeKeyboard,
        };
        // SAFETY: `self.handle` is the running engine's until `drop`; the event
        // and its character, alive to the end of this function, are copied
        // during the call.
        unsafe { ffi::FlutterEngineSendKeyEvent(self.handle, &event, None, std::ptr::null_mut()) };
    }

    /// Announces a texture id. Dart can then render it with `Texture(textureId:)`.
    pub fn register_external_texture(&self, texture_id: i64) {
        // SAFETY: `self.handle` is the running engine's until `drop`.
        unsafe { ffi::FlutterEngineRegisterExternalTexture(self.handle, texture_id) };
    }

    pub fn unregister_external_texture(&self, texture_id: i64) {
        // SAFETY: `self.handle` is the running engine's until `drop`.
        unsafe { ffi::FlutterEngineUnregisterExternalTexture(self.handle, texture_id) };
    }

    /// Tells the engine new pixels exist, which schedules a frame and leads to
    /// `external_texture_frame` being called.
    pub fn mark_texture_frame_available(&self, texture_id: i64) {
        // SAFETY: `self.handle` is the running engine's until `drop`.
        unsafe { ffi::FlutterEngineMarkExternalTextureFrameAvailable(self.handle, texture_id) };
    }

    /// Runs a task the engine posted to the platform runner. Must be called on
    /// the thread that started the engine.
    pub fn run_task(&self, task: &ffi::FlutterTask) {
        // SAFETY: `self.handle` is the running engine's until `drop`, and the task is one it posted.
        unsafe { ffi::FlutterEngineRunTask(self.handle, task) };
    }

    /// The engine's clock, which task deadlines are expressed in.
    pub fn current_time() -> u64 {
        // SAFETY: takes nothing, and reads a clock.
        unsafe { ffi::FlutterEngineGetCurrentTime() }
    }

    /// Sends a message on a platform channel. Dart receives it through a
    /// `BasicMessageChannel` with the JSON codec.
    pub fn send_platform_message(&self, channel: &str, payload: &[u8]) {
        let Ok(channel) = CString::new(channel) else {
            return;
        };
        let message = ffi::FlutterPlatformMessage {
            struct_size: std::mem::size_of::<ffi::FlutterPlatformMessage>(),
            channel: channel.as_ptr(),
            message: payload.as_ptr(),
            message_size: payload.len(),
            ..Default::default()
        };
        // SAFETY: `self.handle` is the running engine's until `drop`; the channel and payload outlive the call, which
        // copies them.
        unsafe { ffi::FlutterEngineSendPlatformMessage(self.handle, &message) };
    }
}

impl Drop for Engine {
    fn drop(&mut self) {
        // SAFETY: the handle is the running engine's, and is not used again.
        unsafe { ffi::FlutterEngineShutdown(self.handle) };
    }
}

fn now_micros() -> usize {
    use std::time::{SystemTime, UNIX_EPOCH};
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_micros() as usize)
        .unwrap_or(0)
}
