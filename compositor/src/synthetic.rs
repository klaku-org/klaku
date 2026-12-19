//! Pointer and key input from a socket, for tests and agents: what a hand on
//! the mouse and keyboard would do, without one.
//!
//! When `KLAKU_INPUT_SOCKET` names a path, the compositor listens there for one
//! event per line, in the window's physical pixels:
//!
//! ```text
//! move 400 300
//! down left
//! up left
//! key AltLeft down
//! key Tab down
//! ```
//!
//! It answers each line with `ok` or an error. Events take the same path as
//! winit's, through the router to the client under the pointer and to the
//! shell, so a drag here behaves like a real drag. Disabled unless enabled,
//! since it lets any of the user's processes act as their pointer.

use log::{info, warn};
use std::io::{BufRead, BufReader, Write};
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::PathBuf;

use winit::event::MouseButton;
use winit::event_loop::EventLoopProxy;

use crate::keys::Key;
use crate::KlakuEvent;

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Synthetic {
    Move(f64, f64),
    Button(MouseButton, bool),
    /// A key by evdev code, pressed or released.
    Key(u32, bool),
}

/// Listens on `KLAKU_INPUT_SOCKET`, if set, on its own thread.
pub fn spawn(proxy: EventLoopProxy<KlakuEvent>) {
    let Some(path) = std::env::var_os("KLAKU_INPUT_SOCKET").map(PathBuf::from) else {
        return;
    };
    let _ = std::fs::remove_file(&path);
    let listener = match UnixListener::bind(&path) {
        Ok(listener) => listener,
        Err(e) => {
            warn!("cannot listen on {}: {e}", path.display());
            return;
        }
    };
    info!("synthetic input on {}", path.display());
    std::thread::spawn(move || {
        for stream in listener.incoming().flatten() {
            let proxy = proxy.clone();
            std::thread::spawn(move || serve(stream, proxy));
        }
    });
}

fn serve(stream: UnixStream, proxy: EventLoopProxy<KlakuEvent>) {
    let Ok(mut out) = stream.try_clone() else {
        return;
    };
    for line in BufReader::new(stream).lines() {
        let Ok(line) = line else { return };
        let answer = match parse(&line) {
            Ok(input) => match proxy.send_event(KlakuEvent::Synthetic(input)) {
                Ok(()) => "ok".to_owned(),
                Err(_) => "the compositor has stopped".to_owned(),
            },
            Err(e) => e,
        };
        if writeln!(out, "{answer}").is_err() {
            return;
        }
    }
}

/// Parses one line: `move <x> <y>`; `down` or `up` with a button (`left` if
/// none is given); or `key` with a key name (`KeyA`, `Tab`, `MetaLeft`) and
/// `down` or `up`.
pub fn parse(line: &str) -> Result<Synthetic, String> {
    let words: Vec<&str> = line.split_whitespace().collect();
    let button = |name: Option<&&str>| match name.copied().unwrap_or("left") {
        "left" => Ok(MouseButton::Left),
        "right" => Ok(MouseButton::Right),
        "middle" => Ok(MouseButton::Middle),
        other => Err(format!("no button called {other}")),
    };
    match words.first().copied() {
        Some("move") => match (
            words.get(1).map(|w| w.parse()),
            words.get(2).map(|w| w.parse()),
        ) {
            (Some(Ok(x)), Some(Ok(y))) => Ok(Synthetic::Move(x, y)),
            _ => Err("move takes x and y".to_owned()),
        },
        Some("down") => Ok(Synthetic::Button(button(words.get(1))?, true)),
        Some("up") => Ok(Synthetic::Button(button(words.get(1))?, false)),
        Some("key") => {
            let key = words
                .get(1)
                .and_then(|name| Key::by_name(name))
                .ok_or_else(|| format!("no key called {}", words.get(1).unwrap_or(&"")))?;
            match words.get(2).copied() {
                Some("down") => Ok(Synthetic::Key(key.evdev, true)),
                Some("up") => Ok(Synthetic::Key(key.evdev, false)),
                _ => Err("key takes a name and down or up".to_owned()),
            }
        }
        _ => Err(format!("not an event: {line}")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lines_are_events() {
        assert_eq!(parse("move 10 20.5"), Ok(Synthetic::Move(10.0, 20.5)));
        assert_eq!(
            parse("down"),
            Ok(Synthetic::Button(MouseButton::Left, true))
        );
        assert_eq!(
            parse("up right"),
            Ok(Synthetic::Button(MouseButton::Right, false))
        );
        assert!(parse("move 10").is_err());
        assert!(parse("down thumb").is_err());
        assert!(parse("jump").is_err());
        assert_eq!(parse("key Tab down"), Ok(Synthetic::Key(15, true)));
        assert!(parse("key Nothing down").is_err());
    }
}
