//! Deciding where an input event goes.
//!
//! Runs on the winit thread. Hit testing happens here, against the rectangles
//! the shell published, so a pointer event reaches a client without a detour
//! through Dart. What crosses to the Wayland thread is already resolved: a
//! texture id and surface-local coordinates.

use std::time::Instant;

use std::collections::{HashMap, HashSet};

use crate::keys::Key;
use crate::layout::SharedLayout;

/// Linux button codes from `linux/input-event-codes.h`, which is what the
/// Wayland protocol speaks.
pub const BTN_LEFT: u32 = 0x110;
pub const BTN_RIGHT: u32 = 0x111;
pub const BTN_MIDDLE: u32 = 0x112;

/// Resolved input, ready for the Wayland thread to hand to a client.
#[derive(Debug, Clone)]
pub enum ClientInput {
    /// `texture_id` of `None` means the pointer left every client, which is
    /// how a surface gets its leave event.
    PointerMotion {
        texture_id: Option<i64>,
        surface_x: f64,
        surface_y: f64,
        time: u32,
    },
    PointerButton {
        /// Client the pointer was over, or `None` for a press that landed on
        /// the shell. Carried because dismissing a popup depends on where the
        /// press was, not on who receives it.
        texture_id: Option<i64>,
        button: u32,
        pressed: bool,
        time: u32,
    },
    Key {
        /// evdev keycode, as delivered by the platform.
        keycode: u32,
        pressed: bool,
        time: u32,
    },
    /// Keyboard focus moved to this client, or away from all of them.
    Focus { texture_id: Option<i64> },
}

/// What the host should do with an event after routing.
pub struct Routed {
    /// Send to a client, if it belongs to one.
    pub to_client: Option<ClientInput>,
    /// Also give it to the shell. Pointer events always are: the shell needs
    /// hover for its own chrome, and clicking a client's content should focus
    /// its window, which is the shell's decision to make.
    pub to_shell: bool,
}

pub struct Router {
    layout: SharedLayout,
    start: Instant,
    /// Texture the pointer is currently inside, so leave events are only sent
    /// when it actually changes.
    pointer_in: Option<i64>,
    /// Last focus told to the Wayland thread, to avoid re-sending it.
    focus_sent: Option<i64>,
    /// Modifiers held, by name.
    held: HashSet<&'static str>,
    /// Keys down, by evdev code, and whether each went to the client and to
    /// the shell: its release goes the same way.
    keys_down: HashMap<u32, (bool, bool)>,
}

impl Router {
    pub fn new(layout: SharedLayout) -> Self {
        Router {
            layout,
            start: Instant::now(),
            pointer_in: None,
            focus_sent: None,
            held: HashSet::new(),
            keys_down: HashMap::new(),
        }
    }

    fn time(&self) -> u32 {
        self.start.elapsed().as_millis() as u32
    }

    /// The window's geometry within its buffer is needed to map screen
    /// coordinates into surface-local ones, so the caller supplies a lookup
    /// rather than this module reaching into the registry.
    pub fn pointer_moved(
        &mut self,
        x: f64,
        y: f64,
        window_geometry: impl Fn(i64) -> Option<(i32, i32, i32, i32)>,
    ) -> Routed {
        let time = self.time();
        let hit = self.layout.hit(x, y);

        let to_client = match hit {
            Some(rect) => {
                let window = window_geometry(rect.texture_id).unwrap_or((0, 0, 1, 1));
                let (sx, sy) = rect.to_surface_local(x, y, window);
                self.pointer_in = Some(rect.texture_id);
                Some(ClientInput::PointerMotion {
                    texture_id: Some(rect.texture_id),
                    surface_x: sx,
                    surface_y: sy,
                    time,
                })
            }
            None => {
                // Only send the leave once, on the transition out.
                if self.pointer_in.take().is_some() {
                    Some(ClientInput::PointerMotion {
                        texture_id: None,
                        surface_x: 0.0,
                        surface_y: 0.0,
                        time,
                    })
                } else {
                    None
                }
            }
        };

        Routed {
            to_client,
            to_shell: true,
        }
    }

    pub fn pointer_button(&mut self, button: u32, pressed: bool) -> Routed {
        // Always forwarded, even when the pointer is over no client at all.
        // A client only receives it while the pointer is inside it — the seat
        // has no focus otherwise — but the Wayland side still needs to see
        // presses that land on the shell, because those are what dismiss an
        // open menu.
        let to_client = Some(ClientInput::PointerButton {
            texture_id: self.pointer_in,
            button,
            pressed,
            time: self.time(),
        });

        Routed {
            to_client,
            to_shell: true,
        }
    }

    /// Keys go to the focused client. The shell does not receive key events on
    /// this path yet: that needs the embedder's key API, which wants HID usage
    /// codes rather than evdev ones.
    /// A key, by its evdev code: to the window with the keyboard, or to
    /// the shell. The shell hears every modifier, whoever has the keyboard,
    /// so it always knows what is held; it has, alone, whatever is pressed
    /// with Super held, Alt+Tab, and every key while no window has the
    /// keyboard. A key goes up where it went down.
    pub fn key(&mut self, keycode: u32, pressed: bool) -> Routed {
        let focused = self.layout.focused();
        let key = Key::by_evdev(keycode);
        let name = key.map(|k| k.name).unwrap_or("");
        let modifier = key.is_some_and(|k| k.is_modifier());

        let (client, shell) = if pressed {
            let held = |names: [&str; 2]| names.iter().any(|n| self.held.contains(n));
            let route = if modifier {
                (focused.is_some(), true)
            } else if held(["MetaLeft", "MetaRight"])
                || (name == "Tab" && held(["AltLeft", "AltRight"]))
            {
                (false, true)
            } else {
                (focused.is_some(), focused.is_none())
            };
            // A repeat keeps where the first press went.
            *self.keys_down.entry(keycode).or_insert(route)
        } else {
            self.keys_down
                .remove(&keycode)
                .unwrap_or((focused.is_some(), false))
        };
        if modifier {
            if pressed {
                self.held.insert(name);
            } else {
                self.held.remove(name);
            }
        }

        Routed {
            to_client: client.then(|| ClientInput::Key {
                keycode,
                pressed,
                time: self.time(),
            }),
            to_shell: shell,
        }
    }

    /// Emits a focus change when the shell's focused window differs from what
    /// the Wayland thread was last told. Called once per input batch, since
    /// the shell publishes focus asynchronously.
    pub fn focus_change(&mut self) -> Option<ClientInput> {
        let focused = self.layout.focused();
        if focused == self.focus_sent {
            return None;
        }
        self.focus_sent = focused;
        Some(ClientInput::Focus {
            texture_id: focused,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::channels::{ContentRect, LayoutMessage};

    fn layout_with(rects: Vec<ContentRect>, focused: Option<i64>) -> SharedLayout {
        let layout = SharedLayout::default();
        layout.apply(LayoutMessage {
            windows: rects,
            focused,
        });
        layout
    }

    fn rect(texture_id: i64, x: f64, y: f64, w: f64, h: f64) -> ContentRect {
        ContentRect {
            texture_id,
            x,
            y,
            width: w,
            height: h,
        }
    }

    #[test]
    fn overlapping_windows_route_to_the_topmost() {
        let layout = layout_with(
            vec![
                rect(1, 0.0, 0.0, 100.0, 100.0),
                rect(2, 50.0, 50.0, 100.0, 100.0),
            ],
            None,
        );
        let mut router = Router::new(layout);

        let routed = router.pointer_moved(60.0, 60.0, |_| Some((0, 0, 100, 100)));
        match routed.to_client {
            Some(ClientInput::PointerMotion { texture_id, .. }) => {
                assert_eq!(texture_id, Some(2), "later entry is on top");
            }
            other => panic!("expected motion, got {other:?}"),
        }
    }

    #[test]
    fn leaving_every_window_sends_exactly_one_leave() {
        let layout = layout_with(vec![rect(1, 0.0, 0.0, 100.0, 100.0)], None);
        let mut router = Router::new(layout);

        router.pointer_moved(50.0, 50.0, |_| Some((0, 0, 100, 100)));

        let leaving = router.pointer_moved(500.0, 500.0, |_| Some((0, 0, 100, 100)));
        assert!(
            matches!(
                leaving.to_client,
                Some(ClientInput::PointerMotion {
                    texture_id: None,
                    ..
                })
            ),
            "first move outside should tell the client the pointer left"
        );

        let still_outside = router.pointer_moved(600.0, 600.0, |_| Some((0, 0, 100, 100)));
        assert!(
            still_outside.to_client.is_none(),
            "leave must not repeat every frame the pointer is outside"
        );
    }

    /// The texture is drawn scaled to fit its rect, so screen coordinates have
    /// to be divided by that scale before a client sees them. A HiDPI factor
    /// makes the two differ by more than rounding.
    #[test]
    fn coordinates_are_mapped_into_surface_space() {
        // 800x600 surface displayed across a 1600x1200 physical rect.
        let layout = layout_with(vec![rect(1, 100.0, 100.0, 1600.0, 1200.0)], None);
        let mut router = Router::new(layout);

        let routed = router.pointer_moved(900.0, 700.0, |_| Some((0, 0, 800, 600)));
        match routed.to_client {
            Some(ClientInput::PointerMotion {
                surface_x,
                surface_y,
                ..
            }) => {
                assert!((surface_x - 400.0).abs() < 0.01, "got {surface_x}");
                assert!((surface_y - 300.0).abs() < 0.01, "got {surface_y}");
            }
            other => panic!("expected motion, got {other:?}"),
        }
    }

    #[test]
    fn keys_go_nowhere_when_no_window_is_focused() {
        let layout = layout_with(vec![rect(1, 0.0, 0.0, 100.0, 100.0)], None);
        let mut router = Router::new(layout);
        assert!(router.key(30, true).to_client.is_none());

        let focused = layout_with(vec![rect(1, 0.0, 0.0, 100.0, 100.0)], Some(1));
        let mut router = Router::new(focused);
        assert!(matches!(
            router.key(30, true).to_client,
            Some(ClientInput::Key { keycode: 30, .. })
        ));
    }

    #[test]
    fn focus_is_only_announced_when_it_changes() {
        let layout = layout_with(vec![rect(1, 0.0, 0.0, 10.0, 10.0)], Some(1));
        let mut router = Router::new(layout);

        assert!(matches!(
            router.focus_change(),
            Some(ClientInput::Focus {
                texture_id: Some(1)
            })
        ));
        assert!(router.focus_change().is_none(), "no repeat for same focus");
    }

    #[test]
    fn buttons_carry_the_surface_the_pointer_was_over() {
        let layout = layout_with(vec![rect(1, 0.0, 0.0, 100.0, 100.0)], None);
        let mut router = Router::new(layout);

        // Presses outside every client are still forwarded: the seat has no
        // focus so no client receives one, but the Wayland side needs to see
        // them to dismiss an open menu.
        let outside = router.pointer_button(BTN_LEFT, true).to_client;
        assert!(matches!(
            outside,
            Some(ClientInput::PointerButton {
                texture_id: None,
                ..
            })
        ));

        router.pointer_moved(50.0, 50.0, |_| Some((0, 0, 100, 100)));
        let inside = router.pointer_button(BTN_LEFT, true).to_client;
        assert!(matches!(
            inside,
            Some(ClientInput::PointerButton {
                texture_id: Some(1),
                ..
            })
        ));
    }

    const META: u32 = 125;
    const ALT: u32 = 56;
    const TAB: u32 = 15;
    const A: u32 = 30;
    const UP: u32 = 103;

    #[test]
    fn keys_go_to_the_window_with_the_keyboard_and_shortcuts_to_the_shell() {
        let mut router = Router::new(layout_with(vec![], Some(1)));
        let to = |r: Routed| (r.to_client.is_some(), r.to_shell);

        assert_eq!(to(router.key(A, true)), (true, false));
        assert_eq!(to(router.key(A, false)), (true, false));

        // A modifier to both; what it holds down, to the shell alone.
        assert_eq!(to(router.key(META, true)), (true, true));
        assert_eq!(to(router.key(UP, true)), (false, true));
        // Up where it went down, though Super is let go first.
        assert_eq!(to(router.key(META, false)), (true, true));
        assert_eq!(to(router.key(UP, false)), (false, true));

        assert_eq!(to(router.key(ALT, true)), (true, true));
        assert_eq!(to(router.key(TAB, true)), (false, true));
        assert_eq!(to(router.key(TAB, false)), (false, true));
        assert_eq!(to(router.key(ALT, false)), (true, true));
    }

    #[test]
    fn with_no_window_in_use_keys_go_to_the_shell() {
        let mut router = Router::new(layout_with(vec![], None));
        let routed = router.key(A, true);
        assert!(routed.to_client.is_none());
        assert!(routed.to_shell);
    }
}
