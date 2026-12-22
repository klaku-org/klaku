use std::fmt;
use std::str::FromStr;

use data_encoding::HEXLOWER;

/// A device's ed25519 public key: its name everywhere, and what Iroh dials.
///
/// Written as 64 lower-case hex digits.
#[derive(Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceId(pub [u8; 32]);

impl fmt::Display for DeviceId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&HEXLOWER.encode(&self.0))
    }
}

impl fmt::Debug for DeviceId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "DeviceId({})", &self.to_string()[..10])
    }
}

impl FromStr for DeviceId {
    type Err = data_encoding::DecodeError;

    fn from_str(text: &str) -> Result<DeviceId, Self::Err> {
        let bytes = HEXLOWER.decode(text.to_ascii_lowercase().as_bytes())?;
        let id = bytes.try_into().map_err(|_| data_encoding::DecodeError {
            position: 0,
            kind: data_encoding::DecodeKind::Length,
        })?;
        Ok(DeviceId(id))
    }
}

impl From<iroh::EndpointId> for DeviceId {
    fn from(id: iroh::EndpointId) -> DeviceId {
        DeviceId(*id.as_bytes())
    }
}

/// A device this one has paired with.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Device {
    pub id: DeviceId,
    /// What the device calls itself, as it said when it last paired.
    pub name: String,
    /// Whether a connection to it is open right now.
    pub online: bool,
}

/// An invitation to pair, carried to the other device by hand.
///
/// Opaque text, so it can be pasted, read aloud or shown as a QR code.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Ticket(pub String);
