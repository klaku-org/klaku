//! The Wayland server.
//!
//! Runs on its own thread with its own calloop loop. It deliberately does no
//! GL work — the raster thread owns the context, and shuttling a context
//! between threads is how compositors acquire impossible bugs. The two sides
//! meet at the shared registry and at the input channel.

mod buffers;
mod handlers;
mod input;
mod requests;
mod state;
mod xdg;

use std::sync::atomic::AtomicBool;
use std::sync::Arc;

use smithay::reexports::calloop::channel::{channel, Event as ChannelEvent, Sender};
use smithay::reexports::calloop::generic::Generic;
use smithay::reexports::calloop::{EventLoop, Interest, LoopSignal, Mode, PostAction};
use smithay::reexports::wayland_server::{Display, DisplayHandle};
use smithay::wayland::socket::ListeningSocketSource;
use winit::event_loop::EventLoopProxy;

use crate::channels::ShellRequest;
use crate::cursor::SharedCursor;
use crate::input::ClientInput;
use crate::surfaces::SharedRegistry;
use crate::KlakuEvent;

use self::state::{KlakuClientState, ServerState};

pub struct Server {
    pub socket_name: String,
    /// Input resolved on the winit thread, delivered here.
    pub input: Sender<ClientInput>,
    /// Window actions the shell asked for.
    pub requests: Sender<ShellRequest>,
    /// Stops the server loop. Unused while the process exits wholesale, but
    /// the handle has to be captured at startup to exist at all.
    #[allow(dead_code)]
    pub signal: LoopSignal,
}

type Ready = Result<
    (
        String,
        Sender<ClientInput>,
        Sender<ShellRequest>,
        LoopSignal,
    ),
    String,
>;

/// Starts the Wayland server on a dedicated thread.
pub fn spawn(
    registry: SharedRegistry,
    cursor: SharedCursor,
    frame_available: Arc<AtomicBool>,
    proxy: EventLoopProxy<KlakuEvent>,
) -> Result<Server, String> {
    let (tx, rx) = std::sync::mpsc::channel::<Ready>();

    std::thread::Builder::new()
        .name("wayland-server".into())
        .spawn(move || {
            if let Err(e) = run(registry, cursor, frame_available, proxy, &tx) {
                let _ = tx.send(Err(e));
            }
        })
        .map_err(|e| format!("could not spawn wayland thread: {e}"))?;

    match rx.recv() {
        Ok(Ok((socket_name, input, requests, signal))) => Ok(Server {
            socket_name,
            input,
            requests,
            signal,
        }),
        Ok(Err(e)) => Err(e),
        Err(e) => Err(format!("wayland thread died during startup: {e}")),
    }
}

fn run(
    registry: SharedRegistry,
    cursor: SharedCursor,
    frame_available: Arc<AtomicBool>,
    proxy: EventLoopProxy<KlakuEvent>,
    ready: &std::sync::mpsc::Sender<Ready>,
) -> Result<(), String> {
    let mut event_loop: EventLoop<ServerState> =
        EventLoop::try_new().map_err(|e| format!("calloop: {e}"))?;
    let display: Display<ServerState> = Display::new().map_err(|e| format!("wl_display: {e}"))?;
    let dh: DisplayHandle = display.handle();

    let mut state = ServerState::new(&dh, registry, cursor, frame_available, proxy)?;

    let socket = ListeningSocketSource::new_auto().map_err(|e| format!("socket: {e}"))?;
    let socket_name = socket.socket_name().to_string_lossy().into_owned();
    let handle = event_loop.handle();

    handle
        .insert_source(
            socket,
            move |client_stream, _, state: &mut ServerState| match state
                .dh
                .insert_client(client_stream, Arc::new(KlakuClientState::default()))
            {
                Ok(_) => eprintln!("[wayland] client connected"),
                Err(e) => eprintln!("[wayland] client rejected: {e}"),
            },
        )
        .map_err(|e| format!("insert socket source: {e}"))?;

    // Drive protocol traffic. Level-triggered on the display fd: readable
    // means some client has requests pending.
    handle
        .insert_source(
            Generic::new(display, Interest::READ, Mode::Level),
            |_, display, state: &mut ServerState| {
                // Safety: calloop hands back the same Display we inserted, and
                // dispatching is confined to this thread.
                unsafe {
                    display
                        .get_mut()
                        .dispatch_clients(state)
                        .map_err(|e| std::io::Error::other(format!("dispatch: {e}")))?;
                }
                Ok(PostAction::Continue)
            },
        )
        .map_err(|e| format!("insert display source: {e}"))?;

    // Input crosses from the winit thread here, so that Wayland objects are
    // only ever touched by this thread.
    let (input_tx, input_rx) = channel::<ClientInput>();
    handle
        .insert_source(input_rx, |event, _, state: &mut ServerState| {
            if let ChannelEvent::Msg(input) = event {
                state.handle_client_input(input);
            }
        })
        .map_err(|e| format!("insert input source: {e}"))?;

    let (request_tx, request_rx) = channel::<ShellRequest>();
    handle
        .insert_source(request_rx, |event, _, state: &mut ServerState| {
            if let ChannelEvent::Msg(request) = event {
                state.handle_shell_request(request);
            }
        })
        .map_err(|e| format!("insert request source: {e}"))?;

    let _ = ready.send(Ok((
        socket_name,
        input_tx,
        request_tx,
        event_loop.get_signal(),
    )));

    event_loop
        .run(None, &mut state, |state| {
            // Requests are answered in batches; without an explicit flush the
            // client sits waiting for a configure that is already written.
            let _ = state.dh.flush_clients();
        })
        .map_err(|e| format!("event loop: {e}"))?;

    Ok(())
}
