//! Carrying out the shell's requests.
//!
//! Every request here becomes an xdg-toplevel message. Note the asymmetry with
//! input: the shell *asks*, and the client decides. A close request may produce
//! a save-changes dialog instead of an exit, and a configure is a suggestion
//! the client acknowledges at its own pace. Nothing here should update shell
//! state directly; the change comes back as a commit.

use log::debug;
use smithay::reexports::wayland_protocols::xdg::shell::server::xdg_toplevel;

use super::state::ServerState;

/// An action the shell asked for on a client's window (`api::close`,
/// `api::resize`, `api::maximize`), carried to this thread.
#[derive(Debug, Clone)]
pub enum ShellRequest {
    Close {
        texture_id: i64,
    },
    /// Size in **physical** pixels, matching what the client renders into.
    Resize {
        texture_id: i64,
        width: i32,
        height: i32,
    },
    Maximize {
        texture_id: i64,
        maximized: bool,
        /// Size to restore to, or fill, in physical pixels.
        width: i32,
        height: i32,
    },
}

impl ServerState {
    pub fn handle_shell_request(&mut self, request: ShellRequest) {
        match request {
            ShellRequest::Close { texture_id } => {
                if let Some(toplevel) = self.toplevels.get(&texture_id) {
                    debug!("close texture {texture_id}");
                    toplevel.send_close();
                }
            }

            ShellRequest::Resize {
                texture_id,
                width,
                height,
            } => {
                if let Some(toplevel) = self.toplevels.get(&texture_id) {
                    toplevel.with_pending_state(|state| {
                        state.size = Some((width.max(1), height.max(1)).into());
                    });
                    // Only sends if something actually changed, so repeated
                    // identical requests do not spam the client with
                    // configures it would have to ack.
                    toplevel.send_pending_configure();
                }
            }

            ShellRequest::Maximize {
                texture_id,
                maximized,
                width,
                height,
            } => {
                if let Some(toplevel) = self.toplevels.get(&texture_id) {
                    toplevel.with_pending_state(|state| {
                        if maximized {
                            state.states.set(xdg_toplevel::State::Maximized);
                        } else {
                            state.states.unset(xdg_toplevel::State::Maximized);
                        }
                        state.size = Some((width.max(1), height.max(1)).into());
                    });
                    toplevel.send_pending_configure();
                }
            }
        }
    }
}
