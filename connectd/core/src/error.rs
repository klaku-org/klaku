use crate::DeviceId;

pub type Result<T> = std::result::Result<T, Error>;

/// Why a call to the service failed.
#[derive(Debug, thiserror::Error)]
pub enum Error {
    #[error(transparent)]
    Io(#[from] std::io::Error),

    #[error("device {0} cannot be reached")]
    Unreachable(DeviceId),

    #[error("not a pairing ticket")]
    InvalidTicket,

    #[error("the other device refused to pair: its invitation was used, expired or never made")]
    Refused,

    #[error("pairing did not finish: {0}")]
    PairingFailed(String),

    #[error("this device has not paired with {0}")]
    UnknownDevice(DeviceId),

    #[error("the stream did not open: {0}")]
    StreamFailed(String),

    #[error("the ping did not come back: {0}")]
    PingFailed(String),

    #[error("this device could not read what it remembered: {0}")]
    Unreadable(String),

    #[error("this device could not listen: {0}")]
    NotListening(String),

    #[error("the device key at {0:?} is not a key")]
    InvalidKey(std::path::PathBuf),
}
