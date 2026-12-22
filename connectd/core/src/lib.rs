//! The core of Klaku Connect: this device's identity, the devices it is
//! paired with, and connections to them.
//!
//! One [`Service`] runs per device, and every Klaku app on the device
//! shares it. Nothing here knows about Android, Flutter or the socket the
//! apps reach it through; the hosts that run it do.

mod device;
mod error;
pub(crate) mod identity;
mod pairing;
mod ping;
mod presence;
mod relays;
mod service;
pub mod socket;
mod store;
mod streams;

pub use device::{Device, DeviceId, Ticket};
pub use error::{Error, Result};
pub use identity::key_path;
pub use ping::{Path, Ping};
pub use relays::Relays;
pub use service::Service;
pub use streams::{Link, Protocol};
