//! The Klaku compositor: a Rust host that embeds the Flutter engine and serves
//! Wayland clients, compositing them into the shell it renders.
//!
//! A library, run by `main.rs`. See README.md for the architecture, and use
//! `klaku-desktop-run` to run it.

mod app;
mod channels;
mod cursor;
mod embedder;
mod engine;
mod frame_debug;
mod gl;
mod input;
mod keys;
mod layout;
mod surfaces;
mod synthetic;
mod tasks;
mod textures;
mod wayland;

use log::{error, info};
use std::path::PathBuf;
use std::sync::atomic::AtomicBool;
use std::sync::Arc;

use winit::event_loop::{ControlFlow, EventLoop};

use crate::app::{App, Paths};
use crate::layout::SharedLayout;

/// Events that wake the winit loop from other threads.
#[derive(Debug, Clone, Copy)]
pub enum KlakuEvent {
    /// Compositor state changed, and the engine needs updating.
    WaylandUpdate,
    /// The engine posted work to the platform task runner.
    EngineTask,
    /// The shell published new content geometry or focus.
    LayoutChanged,
    /// A client requested a move of its window.
    MoveRequest(i64),
    /// A client requested a resize of its window from an edge or corner, named
    /// as the shell names them.
    ResizeRequest(i64, &'static str),
    /// A client's cursor changed ([`cursor::SharedCursor`]).
    CursorChanged,
    /// The shell requested a cursor of its own; `None` hides it.
    ShellCursor(Option<smithay::input::pointer::CursorIcon>),
    /// Pointer input from the synthetic input socket.
    Synthetic(synthetic::Synthetic),
}

/// Runs the compositor until it quits.
pub fn run() {
    // RUST_LOG picks what is shown: by default the compositor's startup
    // and its trouble, and only trouble from the libraries under it (Smithay
    // is chatty at info); `RUST_LOG=klaku_compositor=debug` shows every
    // surface and event.
    env_logger::Builder::from_env(
        env_logger::Env::default().default_filter_or("warn,klaku_compositor=info"),
    )
    .init();

    // The shell shares this process, so it reads this to know it draws a
    // desktop rather than invented windows. Set before any thread starts.
    std::env::set_var("KLAKU_COMPOSITOR", "1");

    let paths = match resolve_paths() {
        Ok(paths) => paths,
        Err(e) => {
            error!("{e}; run `flutter build bundle` in apps/desktop first, or klaku-desktop-run");
            std::process::exit(1);
        }
    };

    frame_debug::spawn();

    let registry = surfaces::shared();
    let layout = SharedLayout::default();
    let frame_available = Arc::new(AtomicBool::new(false));

    let event_loop = EventLoop::<KlakuEvent>::with_user_event()
        .build()
        .expect("event loop");

    // Built on the main thread: the queue records which thread that is, since
    // the engine asks whether a task can run on the current one.
    let tasks = Arc::new(tasks::TaskQueue::new(event_loop.create_proxy()));
    let proxy = event_loop.create_proxy();
    synthetic::spawn(event_loop.create_proxy());

    let client_cursor = cursor::shared();
    let server = match wayland::spawn(
        Arc::clone(&registry),
        Arc::clone(&client_cursor),
        Arc::clone(&frame_available),
        event_loop.create_proxy(),
    ) {
        Ok(server) => server,
        Err(e) => {
            error!("wayland server failed to start: {e}");
            std::process::exit(1);
        }
    };
    info!(
        "wayland server on {} — try: WAYLAND_DISPLAY={} <app>",
        server.socket_name, server.socket_name
    );

    // The engine drives its own frame scheduling; the event loop only has to
    // stay alive and pump input.
    event_loop.set_control_flow(ControlFlow::Wait);
    event_loop
        .run_app(&mut App::new(
            paths,
            registry,
            layout,
            client_cursor,
            frame_available,
            server.input,
            server.requests,
            tasks,
            proxy,
        ))
        .expect("event loop exited with an error");
}

/// The shell's `flutter_assets` and the engine's ICU data: from
/// `KLAKU_SHELL_ASSETS` and `KLAKU_ICU_DATA` if set (as a package sets them),
/// otherwise the working tree's build and the engine it was built with.
fn resolve_paths() -> Result<Paths, String> {
    let assets = match std::env::var_os("KLAKU_SHELL_ASSETS") {
        Some(path) => PathBuf::from(path),
        None => {
            PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../apps/desktop/build/flutter_assets")
        }
    };
    let icu = PathBuf::from(
        std::env::var_os("KLAKU_ICU_DATA").unwrap_or_else(|| env!("KLAKU_DEFAULT_ICU").into()),
    );

    for (label, path) in [("assets", &assets), ("icu", &icu)] {
        if !path.exists() {
            return Err(format!("missing {label}: {}", path.display()));
        }
    }

    Ok(Paths { assets, icu })
}
