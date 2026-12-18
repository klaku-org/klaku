//! Delivering resolved input to clients.
//!
//! Hit testing already happened on the winit thread ([`crate::input`]); by the
//! time an event arrives here it names a texture and carries surface-local
//! coordinates. This module only has to speak `wl_seat`.

use smithay::backend::input::{ButtonState, KeyState};
use smithay::input::keyboard::{FilterResult, Keycode};
use smithay::input::pointer::{ButtonEvent, MotionEvent};
use smithay::reexports::wayland_protocols::xdg::shell::server::xdg_toplevel;
use smithay::utils::SERIAL_COUNTER;

use super::state::ServerState;
use crate::input::ClientInput;
use crate::KlakuEvent;

/// evdev keycodes are offset by 8 in the X11/xkb numbering that Wayland
/// inherited. Getting this wrong shifts every key by a few positions, which
/// looks like a broken keymap rather than an off-by-eight.
const XKB_KEYCODE_OFFSET: u32 = 8;

impl ServerState {
    pub fn handle_client_input(&mut self, event: ClientInput) {
        match event {
            ClientInput::PointerMotion {
                texture_id,
                surface_x,
                surface_y,
                time,
            } => self.pointer_motion(texture_id, surface_x, surface_y, time),

            ClientInput::PointerButton {
                texture_id,
                button,
                pressed,
                time,
            } => self.pointer_button(texture_id, button, pressed, time),

            ClientInput::Key {
                keycode,
                pressed,
                time,
            } => self.keyboard_key(keycode, pressed, time),

            ClientInput::Focus { texture_id } => self.set_keyboard_focus(texture_id),
        }
    }

    /// Closes menus a press falls outside of.
    ///
    /// Standing in for a real Wayland popup grab: a press inside a popup closes
    /// only the submenus that popup opened, and a press anywhere else — another
    /// window, the shell's own chrome, the desktop — closes the whole chain.
    /// Deepest first, because a client that loses a parent popup before its
    /// child is entitled to treat that as a protocol error.
    fn dismiss_popups(&mut self, texture_id: Option<i64>) {
        let doomed = {
            let reg = self.registry.lock().unwrap();
            if !reg.has_popups() {
                return;
            }
            reg.popups_to_dismiss(texture_id)
        };

        for surface_id in doomed {
            let removed = self.registry.lock().unwrap().remove_popup(surface_id);
            let Some(popup_texture) = removed else {
                continue;
            };
            if let Some(popup) = self.popups.remove(&popup_texture) {
                popup.send_popup_done();
            }
            self.surfaces.remove(&popup_texture);
            eprintln!("[wayland] dismissed popup (surface {surface_id})");
        }

        let _ = self.proxy.send_event(KlakuEvent::WaylandUpdate);
    }

    fn pointer_motion(&mut self, texture_id: Option<i64>, x: f64, y: f64, time: u32) {
        let Some(pointer) = self.seat.get_pointer() else {
            return;
        };

        let focus = texture_id
            .and_then(|id| self.surfaces.get(&id).cloned())
            .map(|surface| (surface, (0.0, 0.0).into()));

        self.pointer_focus = focus.as_ref().map(|(s, _)| s.clone());

        pointer.motion(
            self,
            focus,
            &MotionEvent {
                location: (x, y).into(),
                serial: SERIAL_COUNTER.next_serial(),
                time,
            },
        );
        pointer.frame(self);
    }

    fn pointer_button(&mut self, texture_id: Option<i64>, button: u32, pressed: bool, time: u32) {
        // Dismissal happens on press, before the button reaches the client, so
        // a menu closes on the same click that acts elsewhere.
        if pressed {
            self.dismiss_popups(texture_id);
        }

        let Some(pointer) = self.seat.get_pointer() else {
            return;
        };

        pointer.button(
            self,
            &ButtonEvent {
                button,
                state: if pressed {
                    ButtonState::Pressed
                } else {
                    ButtonState::Released
                },
                serial: SERIAL_COUNTER.next_serial(),
                time,
            },
        );
        pointer.frame(self);
    }

    fn keyboard_key(&mut self, keycode: u32, pressed: bool, time: u32) {
        let Some(keyboard) = self.seat.get_keyboard() else {
            return;
        };

        keyboard.input::<(), _>(
            self,
            Keycode::new(keycode + XKB_KEYCODE_OFFSET),
            if pressed {
                KeyState::Pressed
            } else {
                KeyState::Released
            },
            SERIAL_COUNTER.next_serial(),
            time,
            // Nothing is intercepted here: compositor-level shortcuts belong
            // in the router, before the event ever reaches a client.
            |_, _, _| FilterResult::Forward,
        );
    }

    fn set_keyboard_focus(&mut self, texture_id: Option<i64>) {
        let Some(keyboard) = self.seat.get_keyboard() else {
            return;
        };
        let surface = texture_id.and_then(|id| self.surfaces.get(&id).cloned());
        eprintln!("[input] keyboard focus -> texture {texture_id:?}");
        keyboard.set_focus(self, surface, SERIAL_COUNTER.next_serial());

        // The window with the keyboard is the one in use, and told so; every
        // other is not. A toolkit draws a window it is not told is in use as
        // in the background, greyed.
        for (id, toplevel) in &self.toplevels {
            let active = Some(*id) == texture_id;
            let changed = toplevel.with_pending_state(|state| {
                if state.states.contains(xdg_toplevel::State::Activated) == active {
                    return false;
                }
                if active {
                    state.states.set(xdg_toplevel::State::Activated);
                } else {
                    state.states.unset(xdg_toplevel::State::Activated);
                }
                true
            });
            if changed {
                toplevel.send_pending_configure();
            }
        }
    }
}
