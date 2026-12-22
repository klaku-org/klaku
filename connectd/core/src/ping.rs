//! A device's built-in answer to "are you there, and how far away?"
//!
//! The dialling device sends a few bytes and times how long they take to
//! come back. Only paired devices are answered.

use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

use iroh::endpoint::{Connection, VarInt};
use iroh::protocol::{AcceptError, ProtocolHandler};
use iroh::{Endpoint, EndpointAddr};

use crate::store::Store;
use crate::{DeviceId, Error, Result};

/// What this connection is for, and which version of it.
pub const ALPN: &[u8] = b"klaku/ping/1";

/// Said once the answer has been read.
const DONE: VarInt = VarInt::from_u32(0);

/// Said to a device this one has not paired with.
const UNKNOWN: VarInt = VarInt::from_u32(1);

/// The most a ping may carry.
const LONGEST: usize = 64;

/// How a ping went.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Ping {
    /// From sending the bytes to reading them back, on a connection
    /// already open.
    pub round_trip: Duration,
    pub path: Path,
}

/// The way a connection's data travels.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Path {
    /// Straight between the two devices.
    Direct,
    /// Through a relay, because the two could not reach each other.
    Relayed,
}

/// Pings `device` at `address`.
pub async fn ping(endpoint: &Endpoint, device: DeviceId, address: EndpointAddr) -> Result<Ping> {
    let connection = endpoint
        .connect(address, ALPN)
        .await
        .map_err(|_| Error::Unreachable(device))?;
    let (mut sending, mut receiving) = connection.open_bi().await.map_err(failed)?;
    let sent: [u8; 8] = rand::random();
    let started = Instant::now();
    sending.write_all(&sent).await.map_err(failed)?;
    sending.finish().map_err(failed)?;
    let back = receiving.read_to_end(LONGEST).await.map_err(failed)?;
    let round_trip = started.elapsed();
    if back != sent {
        return Err(Error::PingFailed("it came back different".to_owned()));
    }
    let path = path_of(&connection);
    connection.close(DONE, b"pinged");
    Ok(Ping { round_trip, path })
}

/// The path `connection` is sending on now: the one selected, or, while
/// none is marked yet, direct if any direct path is open.
fn path_of(connection: &Connection) -> Path {
    let paths = connection.paths();
    let direct = match paths.iter().find(|path| path.is_selected()) {
        Some(selected) => selected.is_ip(),
        None => paths.iter().any(|path| path.is_ip()),
    };
    if direct { Path::Direct } else { Path::Relayed }
}

/// Answers pings from paired devices.
#[derive(Clone)]
pub struct Answering {
    pub store: Arc<Mutex<Store>>,
}

impl std::fmt::Debug for Answering {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("ping::Answering")
    }
}

impl ProtocolHandler for Answering {
    async fn accept(&self, connection: Connection) -> std::result::Result<(), AcceptError> {
        let device = DeviceId::from(connection.remote_id());
        let known = self
            .store
            .lock()
            .expect("the store is not poisoned")
            .knows(device)
            .map_err(AcceptError::from_err)?;
        if !known {
            connection.close(UNKNOWN, b"not paired");
            return Ok(());
        }
        let (mut sending, mut receiving) = connection.accept_bi().await?;
        let said = receiving
            .read_to_end(LONGEST)
            .await
            .map_err(AcceptError::from_err)?;
        sending.write_all(&said).await.map_err(AcceptError::from_err)?;
        sending.finish().map_err(AcceptError::from_err)?;
        // Held open until the other device has read the answer and closes.
        connection.closed().await;
        Ok(())
    }
}

fn failed(error: impl std::fmt::Display) -> Error {
    Error::PingFailed(error.to_string())
}
