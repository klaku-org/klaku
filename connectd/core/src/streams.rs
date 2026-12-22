//! Streams between apps on paired devices.
//!
//! An app on one device opens a stream to an app on another, naming a
//! protocol of its own (`remote/1`); the app on the other device listens for
//! that protocol. Every app's streams share one Iroh protocol, and a stream
//! begins with a header naming the app and its protocol, because Iroh's
//! router fixes the protocols it answers when it starts while apps come and
//! go. Only paired devices' streams are answered.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use iroh::endpoint::{Connection, RecvStream, SendStream, VarInt};
use iroh::protocol::{AcceptError, ProtocolHandler};
use iroh::{Endpoint, EndpointAddr};
use serde::{Deserialize, Serialize};
use tokio::sync::mpsc;

use crate::store::Store;
use crate::{DeviceId, Error, Result};

/// What this connection is for, and which version of it.
pub const ALPN: &[u8] = b"klaku/stream/1";

/// Said to a device this one has not paired with.
const UNKNOWN: VarInt = VarInt::from_u32(1);

/// Said when no app on this device is listening for the protocol asked for.
const NOBODY_LISTENING: VarInt = VarInt::from_u32(2);

/// How long a header may be.
const LONGEST_HEADER: usize = 1024;

/// How many streams can wait for an app to take them.
const WAITING: usize = 16;

/// Which app a stream is for, and which of its protocols.
#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Protocol {
    pub app: String,
    pub name: String,
}

/// A stream to an app on another device: bytes each way, in order.
pub struct Link {
    /// The device at the other end.
    pub device: DeviceId,
    pub sending: SendStream,
    pub receiving: RecvStream,
    /// Held so the connection lasts as long as the stream.
    pub connection: Connection,
}

impl std::fmt::Debug for Link {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Link").field("device", &self.device).finish()
    }
}

/// The apps on this device listening for streams, by protocol.
#[derive(Default)]
pub struct Listeners {
    listening: Mutex<HashMap<Protocol, mpsc::Sender<Link>>>,
}

impl Listeners {
    /// Listens for streams to `protocol`, replacing whoever listened
    /// before. Listening stops when the receiver is dropped.
    pub fn listen(&self, protocol: Protocol) -> mpsc::Receiver<Link> {
        let (sender, receiver) = mpsc::channel(WAITING);
        self.lock().insert(protocol, sender);
        receiver
    }

    /// Whoever is listening for `protocol`, if anyone still is.
    fn listener(&self, protocol: &Protocol) -> Option<mpsc::Sender<Link>> {
        let mut listening = self.lock();
        match listening.get(protocol) {
            Some(sender) if !sender.is_closed() => Some(sender.clone()),
            Some(_) => {
                listening.remove(protocol);
                None
            }
            None => None,
        }
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<Protocol, mpsc::Sender<Link>>> {
        self.listening.lock().expect("the listeners are not poisoned")
    }
}

/// Opens a stream to `protocol` on `device`, at `address`.
pub async fn open(
    endpoint: &Endpoint,
    device: DeviceId,
    address: EndpointAddr,
    protocol: &Protocol,
) -> Result<Link> {
    let connection = endpoint
        .connect(address, ALPN)
        .await
        .map_err(|_| Error::Unreachable(device))?;
    let (mut sending, receiving) = connection.open_bi().await.map_err(failed)?;
    let header = postcard::to_stdvec(protocol).map_err(failed)?;
    let length = u16::try_from(header.len()).map_err(failed)?;
    sending
        .write_all(&length.to_be_bytes())
        .await
        .map_err(failed)?;
    sending.write_all(&header).await.map_err(failed)?;
    Ok(Link {
        device,
        sending,
        receiving,
        connection,
    })
}

/// Answers streams from paired devices, handing each to the app listening
/// for its protocol.
#[derive(Clone)]
pub struct Answering {
    pub store: Arc<Mutex<Store>>,
    pub listeners: Arc<Listeners>,
}

impl std::fmt::Debug for Answering {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("streams::Answering")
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
        let (sending, mut receiving) = connection.accept_bi().await?;
        let mut length = [0; 2];
        receiving
            .read_exact(&mut length)
            .await
            .map_err(AcceptError::from_err)?;
        let length = usize::from(u16::from_be_bytes(length));
        if length > LONGEST_HEADER {
            connection.close(NOBODY_LISTENING, b"header too long");
            return Ok(());
        }
        let mut header = vec![0; length];
        receiving
            .read_exact(&mut header)
            .await
            .map_err(AcceptError::from_err)?;
        let protocol: Protocol = postcard::from_bytes(&header).map_err(AcceptError::from_err)?;
        let Some(listener) = self.listeners.listener(&protocol) else {
            connection.close(NOBODY_LISTENING, b"nobody is listening");
            return Ok(());
        };
        let link = Link {
            device,
            sending,
            receiving,
            connection: connection.clone(),
        };
        if listener.send(link).await.is_err() {
            connection.close(NOBODY_LISTENING, b"nobody is listening");
            return Ok(());
        }
        // The app holds the link now; the handler waits only so the router
        // does not count the connection as finished.
        connection.closed().await;
        Ok(())
    }
}

fn failed(error: impl std::fmt::Display) -> Error {
    Error::StreamFailed(error.to_string())
}
