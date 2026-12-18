//! The winit application: owns the window, the engine, and input dispatch.

use std::collections::HashSet;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::time::{Duration, Instant};

use raw_window_handle::{HasDisplayHandle, HasWindowHandle};
use smithay::reexports::calloop::channel::Sender;
use winit::application::ApplicationHandler;
use winit::event::{ElementState, Modifiers, MouseButton, WindowEvent};
use winit::event_loop::{ActiveEventLoop, ControlFlow, EventLoopProxy};
use winit::keyboard::{KeyCode, PhysicalKey};
use winit::platform::scancode::PhysicalKeyExtScancode;
use winit::window::{Window, WindowId};

use crate::channels::{
    GestureMessage, LayoutMessage, ShellRequest, GESTURES_CHANNEL, LAYOUT_CHANNEL,
    REQUESTS_CHANNEL, WINDOWS_CHANNEL,
};
use crate::embedder;
use crate::engine::Engine;
use crate::gl::Gl;
use crate::input::{ClientInput, Router, BTN_LEFT, BTN_MIDDLE, BTN_RIGHT};
use crate::layout::SharedLayout;
use crate::surfaces::SharedRegistry;
use crate::synthetic::Synthetic;
use crate::tasks::TaskQueue;
use crate::textures::RenderContext;
use crate::KlakuEvent;

/// Mirrors `kFlutterPointerButtonMousePrimary` from the embedder API.
const FLUTTER_BUTTON_PRIMARY: i64 = 1 << 0;
const FLUTTER_BUTTON_SECONDARY: i64 = 1 << 1;
const FLUTTER_BUTTON_MIDDLE: i64 = 1 << 2;

pub struct Paths {
    pub assets: PathBuf,
    pub icu: PathBuf,
}

pub struct App {
    paths: Paths,
    window: Option<Window>,
    engine: Option<Engine>,
    /// Also held by the engine; kept here to resize the EGL surface.
    gl: Option<Arc<Gl>>,

    registry: SharedRegistry,
    layout: SharedLayout,
    frame_available: Arc<AtomicBool>,
    to_client: Sender<ClientInput>,
    to_requests: Sender<ShellRequest>,
    router: Router,
    tasks: Arc<TaskQueue>,
    /// Used by the engine's message handler to wake this loop.
    proxy: EventLoopProxy<KlakuEvent>,

    /// Texture ids already announced to the engine.
    registered: HashSet<i64>,
    cursor: (f64, f64),
    buttons: i64,
    /// Flutter wants an explicit "a pointer exists" event before any movement.
    pointer_added: bool,
    modifiers: Modifiers,
    /// Rises with each forwarded gesture so the shell can tell repeats apart.
    gesture_serial: u64,
}

impl App {
    #[allow(clippy::too_many_arguments)] // each a channel or a handle the loop owns
    pub fn new(
        paths: Paths,
        registry: SharedRegistry,
        layout: SharedLayout,
        frame_available: Arc<AtomicBool>,
        to_client: Sender<ClientInput>,
        to_requests: Sender<ShellRequest>,
        tasks: Arc<TaskQueue>,
        proxy: EventLoopProxy<KlakuEvent>,
    ) -> Self {
        App {
            paths,
            window: None,
            engine: None,
            gl: None,
            registry,
            router: Router::new(layout.clone()),
            layout,
            frame_available,
            to_client,
            to_requests,
            tasks,
            proxy,
            registered: HashSet::new(),
            cursor: (0.0, 0.0),
            buttons: 0,
            pointer_added: false,
            modifiers: Modifiers::default(),
            gesture_serial: 0,
        }
    }

    /// Reconciles compositor state with the engine: register textures for new
    /// windows, tell the shell the list changed, and flag fresh pixels.
    fn sync_to_engine(&mut self) {
        crate::frame_debug::count(&crate::frame_debug::SYNCS);
        let Some(engine) = self.engine.as_ref() else {
            return;
        };

        let (message, texture_ids, list_changed) = {
            let Ok(mut reg) = self.registry.lock() else {
                return;
            };
            let ids = reg.texture_ids();
            let changed = reg.list_dirty;
            reg.list_dirty = false;
            (reg.to_message(), ids, changed)
        };

        // A texture must be registered before the shell paints a Texture
        // widget referencing it, or the engine drops the frame.
        for id in &texture_ids {
            if self.registered.insert(*id) {
                engine.register_external_texture(*id);
                eprintln!("[main] registered external texture {id}");
            }
        }
        let live: HashSet<i64> = texture_ids.iter().copied().collect();
        for id in self
            .registered
            .difference(&live)
            .copied()
            .collect::<Vec<_>>()
        {
            engine.unregister_external_texture(id);
            self.registered.remove(&id);
        }

        if list_changed {
            match serde_json::to_vec(&message) {
                Ok(payload) => engine.send_platform_message(WINDOWS_CHANNEL, &payload),
                Err(e) => eprintln!("[main] could not encode window list: {e}"),
            }
        }

        if self.frame_available.swap(false, Ordering::AcqRel) {
            for id in texture_ids {
                engine.mark_texture_frame_available(id);
            }
        }
    }

    /// Window geometries come from the registry, which is where the compositor
    /// records what each client last committed.
    fn window_geometry(registry: &SharedRegistry, texture_id: i64) -> Option<(i32, i32, i32, i32)> {
        let reg = registry.lock().ok()?;
        let window = reg.by_texture(texture_id)?;
        // No window geometry set: the whole buffer is the window.
        Some(match window.crop {
            (x, y, w, h) if w > 0 && h > 0 => (x, y, w, h),
            _ => (0, 0, window.width, window.height),
        })
    }

    fn send_to_client(&self, event: ClientInput) {
        if self.to_client.send(event).is_err() {
            eprintln!("[main] wayland thread is gone; input dropped");
        }
    }

    /// The shell publishes focus asynchronously, so it is reconciled on every
    /// input event rather than pushed.
    fn sync_focus(&mut self) {
        if let Some(event) = self.router.focus_change() {
            self.send_to_client(event);
        }
    }

    fn forward_move_request(&mut self, texture_id: i64) {
        let Some(engine) = self.engine.as_ref() else {
            return;
        };
        self.gesture_serial += 1;
        let message = GestureMessage {
            kind: "move",
            texture_id,
            serial: self.gesture_serial,
        };
        match serde_json::to_vec(&message) {
            Ok(payload) => engine.send_platform_message(GESTURES_CHANNEL, &payload),
            Err(e) => eprintln!("[main] could not encode gesture: {e}"),
        }
    }

    /// Drains platform tasks that are due, and parks the loop until the next
    /// one if any remain.
    fn run_due_tasks(&mut self, event_loop: &ActiveEventLoop) {
        let Some(engine) = self.engine.as_ref() else {
            return;
        };

        let now = Engine::current_time();
        let (due, next) = self.tasks.take_due(now);
        for task in &due {
            engine.run_task(task);
        }

        match next {
            Some(deadline) => {
                let delay = Duration::from_nanos(deadline.saturating_sub(now));
                event_loop.set_control_flow(ControlFlow::WaitUntil(Instant::now() + delay));
            }
            None => event_loop.set_control_flow(ControlFlow::Wait),
        }
    }

    /// The pointer at `(x, y)`, in the window's physical pixels: to the
    /// client under it, and always to the shell. Winit's moves come here,
    /// and synthetic ones (`synthetic.rs`).
    fn pointer_moved(&mut self, x: f64, y: f64) {
        self.cursor = (x, y);
        self.sync_focus();

        let registry = Arc::clone(&self.registry);
        let routed = self
            .router
            .pointer_moved(x, y, |id| Self::window_geometry(&registry, id));

        if let Some(event) = routed.to_client {
            self.send_to_client(event);
        }
        if routed.to_shell {
            let phase = if !self.pointer_added {
                self.pointer_added = true;
                embedder::FlutterPointerPhase_kAdd
            } else if self.buttons != 0 {
                embedder::FlutterPointerPhase_kMove
            } else {
                embedder::FlutterPointerPhase_kHover
            };
            if let Some(engine) = self.engine.as_ref() {
                engine.send_pointer_event(phase, x, y, self.buttons);
            }
        }
    }

    /// A button pressed or let go where the pointer is.
    fn pointer_button(&mut self, button: MouseButton, pressed: bool) {
        let Some((flutter_mask, linux_code)) = Self::flutter_button(button) else {
            return;
        };

        self.sync_focus();
        let routed = self.router.pointer_button(linux_code, pressed);
        if let Some(event) = routed.to_client {
            self.send_to_client(event);
        }

        if routed.to_shell {
            if pressed {
                self.buttons |= flutter_mask;
            } else {
                self.buttons &= !flutter_mask;
            }
            let phase = if pressed {
                embedder::FlutterPointerPhase_kDown
            } else {
                embedder::FlutterPointerPhase_kUp
            };
            if let Some(engine) = self.engine.as_ref() {
                engine.send_pointer_event(phase, self.cursor.0, self.cursor.1, self.buttons);
            }
        }
    }

    fn flutter_button(button: MouseButton) -> Option<(i64, u32)> {
        match button {
            MouseButton::Left => Some((FLUTTER_BUTTON_PRIMARY, BTN_LEFT)),
            MouseButton::Right => Some((FLUTTER_BUTTON_SECONDARY, BTN_RIGHT)),
            MouseButton::Middle => Some((FLUTTER_BUTTON_MIDDLE, BTN_MIDDLE)),
            _ => None,
        }
    }
}

impl ApplicationHandler<KlakuEvent> for App {
    fn user_event(&mut self, event_loop: &ActiveEventLoop, event: KlakuEvent) {
        match event {
            KlakuEvent::WaylandUpdate => self.sync_to_engine(),
            KlakuEvent::EngineTask => self.run_due_tasks(event_loop),
            KlakuEvent::LayoutChanged => self.sync_focus(),
            KlakuEvent::MoveRequest(texture_id) => self.forward_move_request(texture_id),
            KlakuEvent::Synthetic(input) => match input {
                Synthetic::Move(x, y) => self.pointer_moved(x, y),
                Synthetic::Button(button, pressed) => self.pointer_button(button, pressed),
            },
        }
    }

    /// Tasks may also become due while the loop is otherwise idle, so the
    /// deadline is re-checked before every wait.
    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        self.run_due_tasks(event_loop);
    }

    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.window.is_some() {
            return;
        }

        let attrs = Window::default_attributes()
            .with_title("Klaku Desktop")
            .with_inner_size(winit::dpi::LogicalSize::new(1280.0, 800.0));
        let window = match event_loop.create_window(attrs) {
            Ok(w) => w,
            Err(e) => {
                eprintln!("[main] could not create window: {e}");
                event_loop.exit();
                return;
            }
        };

        let size = window.inner_size();
        let gl = match Gl::new(
            window.display_handle().unwrap().as_raw(),
            window.window_handle().unwrap().as_raw(),
            size.width as i32,
            size.height as i32,
        ) {
            Ok(gl) => Arc::new(gl),
            Err(e) => {
                eprintln!("[main] EGL setup failed: {e}");
                event_loop.exit();
                return;
            }
        };

        let ctx = match RenderContext::new(Arc::clone(&gl), Arc::clone(&self.registry)) {
            Ok(ctx) => Arc::new(ctx),
            Err(e) => {
                eprintln!("[main] render context failed: {e}");
                event_loop.exit();
                return;
            }
        };

        let layout = self.layout.clone();
        let layout_proxy = self.proxy.clone();
        let to_requests = self.to_requests.clone();
        let engine = match Engine::run(
            ctx,
            &self.paths.assets,
            &self.paths.icu,
            Arc::clone(&self.tasks),
            move |channel, payload| match channel {
                // The shell publishing where it painted each client's content.
                LAYOUT_CHANNEL => match serde_json::from_slice::<LayoutMessage>(payload) {
                    Ok(message) => {
                        layout.apply(message);
                        // Focus must follow the shell immediately, not wait
                        // for the next input event -- a window can be focused
                        // with the pointer perfectly still.
                        let _ = layout_proxy.send_event(KlakuEvent::LayoutChanged);
                    }
                    Err(e) => eprintln!("[main] bad layout message: {e}"),
                },

                // The shell asking for something to happen to a window.
                REQUESTS_CHANNEL => match serde_json::from_slice::<ShellRequest>(payload) {
                    Ok(request) => {
                        if to_requests.send(request).is_err() {
                            eprintln!("[main] wayland thread is gone; request dropped");
                        }
                    }
                    Err(e) => eprintln!("[main] bad shell request: {e}"),
                },

                // Flutter's own channels (mousecursor, platform, textinput)
                // arrive here too; they are answered generically in engine.rs.
                other if !other.starts_with("flutter/") => {
                    eprintln!("[main] message on unknown channel {other}")
                }
                _ => {}
            },
        ) {
            Ok(engine) => engine,
            Err(e) => {
                eprintln!("[main] engine failed to start: {e}");
                event_loop.exit();
                return;
            }
        };

        engine.send_window_metrics(
            size.width as usize,
            size.height as usize,
            window.scale_factor(),
        );
        eprintln!(
            "[main] engine running, {}x{} @ {}x",
            size.width,
            size.height,
            window.scale_factor()
        );

        self.engine = Some(engine);
        self.window = Some(window);
        self.gl = Some(gl);
    }

    fn window_event(&mut self, event_loop: &ActiveEventLoop, _id: WindowId, event: WindowEvent) {
        if self.engine.is_none() {
            return;
        }

        match event {
            WindowEvent::CloseRequested => event_loop.exit(),

            WindowEvent::Resized(size) => {
                if let Some(gl) = self.gl.as_ref() {
                    gl.resize(size.width as i32, size.height as i32);
                }
                if let (Some(window), Some(engine)) = (self.window.as_ref(), self.engine.as_ref()) {
                    engine.send_window_metrics(
                        size.width as usize,
                        size.height as usize,
                        window.scale_factor(),
                    );
                }
            }

            WindowEvent::CursorMoved { position, .. } => self.pointer_moved(position.x, position.y),

            WindowEvent::MouseInput { state, button, .. } => {
                self.pointer_button(button, state == ElementState::Pressed)
            }

            WindowEvent::ModifiersChanged(modifiers) => self.modifiers = modifiers,

            WindowEvent::KeyboardInput { event, .. } => {
                let pressed = event.state == ElementState::Pressed;

                // Quit is Ctrl+Alt+Q, not Escape: clients need Escape far more
                // than the compositor does. This is the only key the
                // compositor claims, and it is claimed before routing so a
                // focused client can never swallow it.
                let state = self.modifiers.state();
                if pressed
                    && state.control_key()
                    && state.alt_key()
                    && event.physical_key == PhysicalKey::Code(KeyCode::KeyQ)
                {
                    event_loop.exit();
                    return;
                }

                let Some(scancode) = event.physical_key.to_scancode() else {
                    return;
                };

                self.sync_focus();
                let routed = self.router.key(scancode, pressed);
                if let Some(event) = routed.to_client {
                    self.send_to_client(event);
                }
            }

            _ => {}
        }
    }
}
