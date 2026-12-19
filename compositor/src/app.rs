//! The winit application: owns the window, the engine, and input dispatch.

use log::{debug, error, info, warn};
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
use winit::window::{CursorIcon, CustomCursor, Window, WindowId};

use crate::channels::{
    GestureMessage, LayoutMessage, ShellRequest, GESTURES_CHANNEL, LAYOUT_CHANNEL,
    REQUESTS_CHANNEL, WINDOWS_CHANNEL,
};
use crate::cursor::{self, ClientCursor, SharedCursor};
use crate::embedder;
use crate::engine::Engine;
use crate::gl::Gl;
use crate::input::{ClientInput, Router, BTN_LEFT, BTN_MIDDLE, BTN_RIGHT};
use crate::keys::Key;
use crate::layout::SharedLayout;
use crate::surfaces::SharedRegistry;
use crate::synthetic::Synthetic;
use crate::tasks::TaskQueue;
use crate::textures::RenderContext;
use crate::KlakuEvent;

/// Where the framework takes raw key messages.
const KEY_EVENT_CHANNEL: &str = "flutter/keyevent";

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
    // Dropped in this order: the engine stops drawing, then the EGL surface
    // goes, and only then the window it was made over.
    engine: Option<Engine>,
    /// Shared with the engine; kept here to resize the EGL surface.
    gl: Option<Arc<Gl>>,
    window: Option<Window>,

    registry: SharedRegistry,
    layout: SharedLayout,
    /// The cursor clients last requested.
    client_cursor: SharedCursor,
    /// The cursor the shell last requested; `None` hides it.
    shell_cursor: Option<CursorIcon>,
    /// Whether the pointer is over a client's content, where the client's
    /// cursor applies.
    over_client: bool,
    /// What's currently shown: whose cursor, and which client cursor by its
    /// change count, so the cursor is only set when it changes.
    shown: Option<(bool, u64, Option<CursorIcon>)>,
    /// Keys currently held that the shell was told about, by evdev code.
    shell_keys: HashSet<u32>,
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
    /// Flutter requires an explicit pointer-added event before any movement.
    pointer_added: bool,
    modifiers: Modifiers,
    /// Incremented for each forwarded gesture, so the shell can tell repeats
    /// apart.
    gesture_serial: u64,
}

impl App {
    #[allow(clippy::too_many_arguments)] // each a channel or a handle the loop owns
    pub fn new(
        paths: Paths,
        registry: SharedRegistry,
        layout: SharedLayout,
        client_cursor: SharedCursor,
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
            client_cursor,
            shell_cursor: Some(CursorIcon::Default),
            over_client: false,
            shown: None,
            shell_keys: HashSet::new(),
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

    /// Syncs compositor state to the engine: registers textures for new
    /// windows, tells the shell when the window list changed, and marks fresh
    /// frames available.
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
                debug!("registered external texture {id}");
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
                Err(e) => warn!("could not encode window list: {e}"),
            }
        }

        if self.frame_available.swap(false, Ordering::AcqRel) {
            for id in texture_ids {
                engine.mark_texture_frame_available(id);
            }
        }
    }

    /// A window's geometry within its buffer, from the registry, where the
    /// compositor records what each client last committed.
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
            warn!("wayland thread is gone; input dropped");
        }
    }

    /// The shell publishes focus asynchronously, so it's reconciled on every
    /// input event rather than pushed.
    fn sync_focus(&mut self) {
        if let Some(event) = self.router.focus_change() {
            self.send_to_client(event);
        }
    }

    /// Forwards a client's move (no `edge`) or resize request to the shell to
    /// carry out.
    fn forward_gesture(&mut self, texture_id: i64, edge: Option<&'static str>) {
        let Some(engine) = self.engine.as_ref() else {
            return;
        };
        self.gesture_serial += 1;
        let message = GestureMessage {
            kind: if edge.is_some() { "resize" } else { "move" },
            texture_id,
            edge,
            serial: self.gesture_serial,
        };
        match serde_json::to_vec(&message) {
            Ok(payload) => engine.send_platform_message(GESTURES_CHANNEL, &payload),
            Err(e) => warn!("could not encode gesture: {e}"),
        }
    }

    /// Runs platform tasks that are due, and sets the loop to wake at the next
    /// deadline if any remain.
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

    /// Handles the pointer moving to `(x, y)` in the window's physical pixels:
    /// sends it to the client underneath, and always to the shell. Used for
    /// winit's moves and synthetic ones (`synthetic.rs`).
    fn pointer_moved(&mut self, x: f64, y: f64) {
        self.cursor = (x, y);
        self.sync_focus();

        let registry = Arc::clone(&self.registry);
        let routed = self
            .router
            .pointer_moved(x, y, |id| Self::window_geometry(&registry, id));

        self.over_client = matches!(
            routed.to_client,
            Some(ClientInput::PointerMotion {
                texture_id: Some(_),
                ..
            })
        ) || (routed.to_client.is_none() && self.over_client);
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

    /// Shows the client's cursor over its content and the shell's cursor
    /// elsewhere, on the window the desktop is drawn in.
    fn show_cursor(&mut self, event_loop: &ActiveEventLoop) {
        let Some(window) = self.window.as_ref() else {
            return;
        };
        let (client, generation) = match self.client_cursor.lock() {
            Ok(state) => (state.cursor.clone(), state.generation),
            Err(_) => return,
        };
        let wanted = if self.over_client {
            (true, generation, None)
        } else {
            (false, 0, self.shell_cursor)
        };
        if self.shown == Some(wanted) {
            return;
        }
        self.shown = Some(wanted);
        let show = if self.over_client {
            client
        } else {
            match self.shell_cursor {
                Some(icon) => ClientCursor::Named(icon),
                None => ClientCursor::Hidden,
            }
        };
        let whose = if self.over_client { "client" } else { "shell" };
        match &show {
            ClientCursor::Image { width, height, .. } => {
                debug!("{whose}: an image {width}x{height}")
            }
            ClientCursor::Named(icon) => debug!("{whose}: {icon:?}"),
            ClientCursor::Hidden => debug!("{whose}: hidden"),
        }
        match show {
            ClientCursor::Hidden => window.set_cursor_visible(false),
            ClientCursor::Named(icon) => {
                window.set_cursor_visible(true);
                window.set_cursor(icon);
            }
            ClientCursor::Image {
                rgba,
                width,
                height,
                hotspot,
            } => {
                window.set_cursor_visible(true);
                match CustomCursor::from_rgba(rgba, width, height, hotspot.0, hotspot.1) {
                    Ok(source) => window.set_cursor(event_loop.create_custom_cursor(source)),
                    Err(e) => {
                        warn!("a client's cursor could not be shown: {e}");
                        window.set_cursor(CursorIcon::Default);
                    }
                }
            }
        }
    }

    /// Handles a key by evdev code, from winit or the input socket: sends it to
    /// the focused client, the shell, or both, as the router decides. `typed`
    /// is the character it types on the current layout, and `text` its text.
    fn key(&mut self, scancode: u32, pressed: bool, typed: Option<char>, text: Option<String>) {
        self.sync_focus();
        let routed = self.router.key(scancode, pressed);
        if let Some(event) = routed.to_client {
            self.send_to_client(event);
        }
        if !routed.to_shell {
            return;
        }
        let (Some(engine), Some(key)) = (self.engine.as_ref(), Key::by_evdev(scancode)) else {
            return;
        };
        // Flutter asserts on a key down twice or up without down: a second
        // press is a repeat, a release of a key the shell never had nothing.
        let kind = match (pressed, self.shell_keys.contains(&scancode)) {
            (true, false) => embedder::FlutterKeyEventType_kFlutterKeyEventTypeDown,
            (true, true) => embedder::FlutterKeyEventType_kFlutterKeyEventTypeRepeat,
            (false, true) => embedder::FlutterKeyEventType_kFlutterKeyEventTypeUp,
            (false, false) => return,
        };
        if pressed {
            self.shell_keys.insert(scancode);
        } else {
            self.shell_keys.remove(&scancode);
        }
        // A character's logical key is the character, lower case, as a
        // shortcut names it; any other key's is its own.
        let logical = match typed.or(key.base()) {
            Some(c) if key.base().is_some() => c.to_lowercase().next().unwrap_or(c) as u64,
            _ => key.logical(),
        };
        let text = if pressed {
            text.or_else(|| key.base().map(String::from))
        } else {
            None
        };
        engine.send_key_event(kind, key.physical, logical, text.as_deref());

        // The framework holds key events until the raw message that follows
        // them on `flutter/keyevent`, as a toolkit's embedder sends it, and
        // only then hands them on: that message, in GTK's terms (its key
        // code, evdev + 8, and its modifier mask).
        let held = |names: &[&str]| {
            self.shell_keys
                .iter()
                .filter_map(|code| Key::by_evdev(*code))
                .any(|k| names.contains(&k.name))
        };
        let mut modifiers = 0u32;
        if held(&["ShiftLeft", "ShiftRight"]) {
            modifiers |= 1;
        }
        if held(&["ControlLeft", "ControlRight"]) {
            modifiers |= 1 << 2;
        }
        if held(&["AltLeft", "AltRight"]) {
            modifiers |= 1 << 3;
        }
        if held(&["MetaLeft", "MetaRight"]) {
            modifiers |= 1 << 26;
        }
        let raw = serde_json::json!({
            "type": if pressed { "keydown" } else { "keyup" },
            "keymap": "linux",
            "toolkit": "gtk",
            "scanCode": scancode + 8,
            "keyCode": 0,
            "modifiers": modifiers,
            "unicodeScalarValues": text.as_deref().and_then(|t| t.chars().next()).map_or(0, |c| c as u32),
        });
        engine.send_platform_message(KEY_EVENT_CHANNEL, raw.to_string().as_bytes());
    }

    /// Handles a button pressed or released at the pointer's position.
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

    /// Opens the window, creates the GL context on it, and starts the engine
    /// drawing the shell into it.
    fn start(&mut self, event_loop: &ActiveEventLoop) -> Result<(), String> {
        let attrs = Window::default_attributes()
            .with_title("Klaku Desktop")
            .with_inner_size(winit::dpi::LogicalSize::new(1280.0, 800.0));
        let window = event_loop
            .create_window(attrs)
            .map_err(|e| format!("could not create window: {e}"))?;

        let size = window.inner_size();
        let display = window
            .display_handle()
            .map_err(|e| format!("the window has no display: {e}"))?;
        let handle = window
            .window_handle()
            .map_err(|e| format!("the window has no handle: {e}"))?;
        let gl = Gl::new(
            display.as_raw(),
            handle.as_raw(),
            size.width as i32,
            size.height as i32,
        )
        .map_err(|e| format!("EGL setup failed: {e}"))?;
        let gl = Arc::new(gl);

        let ctx = RenderContext::new(Arc::clone(&gl), Arc::clone(&self.registry))
            .map_err(|e| format!("render context failed: {e}"))?;
        let messages = ShellMessages {
            layout: self.layout.clone(),
            proxy: self.proxy.clone(),
            to_requests: self.to_requests.clone(),
        };
        let engine = Engine::run(
            Arc::new(ctx),
            &self.paths.assets,
            &self.paths.icu,
            Arc::clone(&self.tasks),
            move |channel, payload| messages.handle(channel, payload),
        )
        .map_err(|e| format!("engine failed to start: {e}"))?;

        engine.send_window_metrics(
            size.width as usize,
            size.height as usize,
            window.scale_factor(),
        );
        info!(
            "engine running, {}x{} @ {}x",
            size.width,
            size.height,
            window.scale_factor()
        );

        self.engine = Some(engine);
        self.gl = Some(gl);
        self.window = Some(window);
        Ok(())
    }
}

impl ApplicationHandler<KlakuEvent> for App {
    fn user_event(&mut self, event_loop: &ActiveEventLoop, event: KlakuEvent) {
        match event {
            KlakuEvent::WaylandUpdate => self.sync_to_engine(),
            KlakuEvent::EngineTask => self.run_due_tasks(event_loop),
            KlakuEvent::LayoutChanged => self.sync_focus(),
            KlakuEvent::MoveRequest(texture_id) => self.forward_gesture(texture_id, None),
            KlakuEvent::ResizeRequest(texture_id, edge) => {
                self.forward_gesture(texture_id, Some(edge))
            }
            KlakuEvent::Synthetic(input) => match input {
                Synthetic::Move(x, y) => {
                    self.pointer_moved(x, y);
                    self.show_cursor(event_loop);
                }
                Synthetic::Button(button, pressed) => self.pointer_button(button, pressed),
                Synthetic::Key(scancode, pressed) => self.key(scancode, pressed, None, None),
            },
            KlakuEvent::CursorChanged => self.show_cursor(event_loop),
            KlakuEvent::ShellCursor(icon) => {
                self.shell_cursor = icon;
                self.show_cursor(event_loop);
            }
        }
    }

    /// Tasks can also become due while the loop is idle, so the next deadline
    /// is re-checked before every wait.
    fn about_to_wait(&mut self, event_loop: &ActiveEventLoop) {
        self.run_due_tasks(event_loop);
    }

    fn resumed(&mut self, event_loop: &ActiveEventLoop) {
        if self.window.is_some() {
            return;
        }
        if let Err(e) = self.start(event_loop) {
            error!("{e}");
            event_loop.exit();
        }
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

            WindowEvent::CursorMoved { position, .. } => {
                self.pointer_moved(position.x, position.y);
                self.show_cursor(event_loop);
            }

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
                // What the key types on this layout, for the shell's
                // logical key and its text.
                let typed = match &event.logical_key {
                    winit::keyboard::Key::Character(c) => c.chars().next(),
                    _ => None,
                };
                let text = event.text.as_ref().map(|t| t.to_string());
                self.key(scancode, pressed, typed, text);
            }

            _ => {}
        }
    }
}

/// Handles the shell's channel messages on the engine's platform thread: where
/// it painted each client, window requests, and its own cursor.
struct ShellMessages {
    layout: SharedLayout,
    proxy: EventLoopProxy<KlakuEvent>,
    to_requests: Sender<ShellRequest>,
}

impl ShellMessages {
    /// The reply to a message on `channel`, or `None` for "not implemented".
    fn handle(&self, channel: &str, payload: &[u8]) -> Option<Vec<u8>> {
        match channel {
            // Where the shell painted each client's content.
            LAYOUT_CHANNEL => {
                match serde_json::from_slice::<LayoutMessage>(payload) {
                    Ok(message) => {
                        self.layout.apply(message);
                        // Focus follows the shell at once, not at the next
                        // input event: a window can be focused with the
                        // pointer perfectly still.
                        let _ = self.proxy.send_event(KlakuEvent::LayoutChanged);
                    }
                    Err(e) => warn!("bad layout message: {e}"),
                }
                None
            }
            // Something to happen to a window.
            REQUESTS_CHANNEL => {
                match serde_json::from_slice::<ShellRequest>(payload) {
                    Ok(request) => {
                        if self.to_requests.send(request).is_err() {
                            warn!("wayland thread is gone; request dropped");
                        }
                    }
                    Err(e) => warn!("bad shell request: {e}"),
                }
                None
            }
            // The shell's own cursor: a grip's arrows, a button's hand.
            cursor::MOUSE_CURSOR_CHANNEL => {
                let icon = cursor::shell_cursor(payload)?;
                let _ = self.proxy.send_event(KlakuEvent::ShellCursor(icon));
                Some(cursor::SUCCESS_NULL.to_vec())
            }
            // Flutter's other channels (platform, textinput) arrive here too,
            // and are answered "not implemented" in engine.rs.
            other if !other.starts_with("flutter/") => {
                warn!("message on unknown channel {other}");
                None
            }
            _ => None,
        }
    }
}
