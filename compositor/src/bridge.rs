//! The compositor's side of the API the shell calls (`api.rs`): the streams
//! open to the shell, and where its calls go.
//!
//! The bridge's functions are free functions that Dart calls on its own
//! thread, so what they reach is held here, set once by [`connect`] before the
//! engine starts. The streams are fed from the winit and Wayland threads; a
//! sink posts to a Dart port and can be added to from any thread.

use std::sync::{Mutex, OnceLock};

use log::warn;
use smithay::reexports::calloop::channel::Sender;
use winit::event_loop::EventLoopProxy;

use crate::api::{ContentRect, Edge, Resize, Windows};
use crate::frb_generated::StreamSink;
use crate::layout::SharedLayout;
use crate::wayland::ShellRequest;
use crate::KlakuEvent;

struct Connection {
    layout: SharedLayout,
    proxy: Mutex<EventLoopProxy<KlakuEvent>>,
    requests: Mutex<Sender<ShellRequest>>,
}

static CONNECTION: OnceLock<Connection> = OnceLock::new();

/// The shell's stream of window lists, and the last list, which a stream
/// opened later is sent first.
static WINDOWS: Mutex<(Option<StreamSink<Windows>>, Option<Windows>)> = Mutex::new((None, None));
static MOVES: Mutex<Option<StreamSink<i64>>> = Mutex::new(None);
static RESIZES: Mutex<Option<StreamSink<Resize>>> = Mutex::new(None);

/// Sets what the shell's calls reach. Called once, before the engine starts.
pub fn connect(
    layout: SharedLayout,
    proxy: EventLoopProxy<KlakuEvent>,
    requests: Sender<ShellRequest>,
) {
    let connection = Connection {
        layout,
        proxy: Mutex::new(proxy),
        requests: Mutex::new(requests),
    };
    if CONNECTION.set(connection).is_err() {
        warn!("the shell's bridge was connected twice; the first stays");
    }
}

/// Sends the window list to the shell, and keeps it for a stream opened later.
pub fn send_windows(windows: Windows) {
    let Ok(mut state) = WINDOWS.lock() else {
        return;
    };
    let (sink, last) = &mut *state;
    if let Some(sink) = sink {
        if sink.add(windows.clone()).is_err() {
            warn!("the shell's window stream is closed");
        }
    }
    *last = Some(windows);
}

/// Tells the shell that a window's client asked to be moved.
pub fn send_move(texture_id: i64) {
    if let Ok(Some(sink)) = MOVES.lock().as_deref() {
        let _ = sink.add(texture_id);
    }
}

/// Tells the shell that a window's client asked to be resized from `edge`.
pub fn send_resize(texture_id: i64, edge: Edge) {
    if let Ok(Some(sink)) = RESIZES.lock().as_deref() {
        let _ = sink.add(Resize { texture_id, edge });
    }
}

pub(crate) fn watch_windows(sink: StreamSink<Windows>) {
    let Ok(mut state) = WINDOWS.lock() else {
        return;
    };
    let (current, last) = &mut *state;
    if let Some(windows) = last {
        let _ = sink.add(windows.clone());
    }
    *current = Some(sink);
}

pub(crate) fn watch_moves(sink: StreamSink<i64>) {
    if let Ok(mut current) = MOVES.lock() {
        *current = Some(sink);
    }
}

pub(crate) fn watch_resizes(sink: StreamSink<Resize>) {
    if let Ok(mut current) = RESIZES.lock() {
        *current = Some(sink);
    }
}

pub(crate) fn show_content(windows: Vec<ContentRect>, focused: Option<i64>) {
    let Some(connection) = CONNECTION.get() else {
        return;
    };
    connection.layout.apply(windows, focused);
    // Focus follows the shell at once, not at the next input event: a window
    // can be focused with the pointer perfectly still.
    if let Ok(proxy) = connection.proxy.lock() {
        let _ = proxy.send_event(KlakuEvent::LayoutChanged);
    }
}

pub(crate) fn request(request: ShellRequest) {
    let Some(connection) = CONNECTION.get() else {
        return;
    };
    let sent = connection
        .requests
        .lock()
        .is_ok_and(|requests| requests.send(request).is_ok());
    if !sent {
        warn!("wayland thread is gone; request dropped");
    }
}
