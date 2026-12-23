//! Which paired devices are online.
//!
//! Each device holds a connection open to every device it is paired with,
//! dialling again with a growing pause while one cannot be reached. A
//! device is online while at least one connection to it is open, in
//! either direction, so a device that comes back is seen as soon as it
//! dials, without waiting for this one's next try.
//!
//! A device that says it has not paired with this one has forgotten it,
//! whether it says so by closing a connection held open or by refusing a
//! dial after being offline. That is reported on the presence's
//! `forgotten` channel, for this device to forget it in turn, so neither
//! keeps a pairing the other has dropped.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use iroh::endpoint::{Connection, ConnectionError, VarInt};
use iroh::protocol::{AcceptError, ProtocolHandler};
use iroh::{Endpoint, EndpointAddr};
use tokio::sync::{mpsc, watch};
use tokio::task::JoinHandle;

use crate::DeviceId;
use crate::store::Store;

/// What this connection is for, and which version of it.
pub const ALPN: &[u8] = b"klaku/presence/1";

/// Said to a device this one has not paired with, or has just forgotten.
const UNKNOWN: VarInt = VarInt::from_u32(1);

/// How long a dial may take before the device counts as unreachable.
const DIAL: Duration = Duration::from_secs(15);

/// The pause after the first failed dial, doubled after each one after.
const FIRST_PAUSE: Duration = Duration::from_secs(2);

/// The longest pause between dials to a device that cannot be reached.
const LONGEST_PAUSE: Duration = Duration::from_secs(60);

/// The connections open to each device.
pub struct Presence {
    open: Mutex<Open>,
    changed: watch::Sender<()>,
    forgotten: mpsc::UnboundedSender<DeviceId>,
}

/// The connections open to each device, each under a number of its own so
/// the one that closes can be told from the others.
#[derive(Default)]
struct Open {
    connections: HashMap<DeviceId, HashMap<u64, Connection>>,
    next: u64,
}

impl Presence {
    /// Starts with nobody online, saying on `changed` whenever that
    /// changes, and on `forgotten` which device has forgotten this one.
    pub fn new(
        changed: watch::Sender<()>,
        forgotten: mpsc::UnboundedSender<DeviceId>,
    ) -> Arc<Presence> {
        Arc::new(Presence {
            open: Mutex::default(),
            changed,
            forgotten,
        })
    }

    /// Whether a connection to `device` is open.
    pub fn is_online(&self, device: DeviceId) -> bool {
        self.lock().connections.contains_key(&device)
    }

    /// Closes every connection to `device`, telling it this device has not
    /// paired with it.
    pub fn close(&self, device: DeviceId) {
        let closing = self.lock().connections.remove(&device).unwrap_or_default();
        for connection in closing.into_values() {
            connection.close(UNKNOWN, b"not paired");
        }
        self.changed.send_replace(());
    }

    /// Counts `connection` to `device` as open until the returned guard is
    /// dropped.
    fn connected(self: &Arc<Self>, device: DeviceId, connection: &Connection) -> Online {
        let mut open = self.lock();
        let number = open.next;
        open.next += 1;
        open.connections
            .entry(device)
            .or_default()
            .insert(number, connection.clone());
        drop(open);
        self.changed.send_replace(());
        Online {
            presence: Arc::clone(self),
            device,
            number,
        }
    }

    /// Reports `device` as having forgotten this one, if that is why
    /// `closed` says the connection ended, and answers whether it was.
    fn forgot_us(&self, device: DeviceId, closed: &ConnectionError) -> bool {
        let forgot = matches!(closed, ConnectionError::ApplicationClosed(close) if close.error_code == UNKNOWN);
        if forgot {
            self.forgotten.send(device).ok();
        }
        forgot
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, Open> {
        self.open.lock().expect("presence is not poisoned")
    }
}

/// One open connection to a device, counted until dropped.
struct Online {
    presence: Arc<Presence>,
    device: DeviceId,
    number: u64,
}

impl Drop for Online {
    fn drop(&mut self) {
        let mut open = self.presence.lock();
        if let Some(connections) = open.connections.get_mut(&self.device) {
            connections.remove(&self.number);
            if connections.is_empty() {
                open.connections.remove(&self.device);
            }
        }
        drop(open);
        self.presence.changed.send_replace(());
    }
}

/// Answers a paired device keeping in touch with this one.
#[derive(Clone)]
pub struct Answering {
    pub store: Arc<Mutex<Store>>,
    pub presence: Arc<Presence>,
}

impl std::fmt::Debug for Answering {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("presence::Answering")
    }
}

impl ProtocolHandler for Answering {
    async fn accept(&self, connection: Connection) -> Result<(), AcceptError> {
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
        let _online = self.presence.connected(device, &connection);
        let closed = connection.closed().await;
        self.presence.forgot_us(device, &closed);
        Ok(())
    }
}

/// Keeps a connection open to each paired device, one task each.
pub struct KeepingInTouch {
    endpoint: Endpoint,
    presence: Arc<Presence>,
    tasks: Mutex<HashMap<DeviceId, JoinHandle<()>>>,
}

impl KeepingInTouch {
    pub fn new(endpoint: Endpoint, presence: Arc<Presence>) -> KeepingInTouch {
        KeepingInTouch {
            endpoint,
            presence,
            tasks: Mutex::default(),
        }
    }

    /// Starts keeping in touch with `device`, at `address` or wherever it
    /// can be looked up, unless that has already started.
    pub fn start(&self, device: DeviceId, address: EndpointAddr) {
        let mut tasks = self.lock();
        if tasks.get(&device).is_some_and(|task| !task.is_finished()) {
            return;
        }
        let endpoint = self.endpoint.clone();
        let presence = Arc::clone(&self.presence);
        let task = tokio::spawn(keep_in_touch(endpoint, presence, device, address));
        tasks.insert(device, task);
    }

    /// Stops keeping in touch with `device`.
    pub fn stop(&self, device: DeviceId) {
        if let Some(task) = self.lock().remove(&device) {
            task.abort();
        }
    }

    /// Stops every task.
    pub fn stop_all(&self) {
        for (_, task) in self.lock().drain() {
            task.abort();
        }
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<DeviceId, JoinHandle<()>>> {
        self.tasks.lock().expect("the tasks are not poisoned")
    }
}

/// Holds a connection open to `device`, dialling again whenever it drops,
/// until the device says it has forgotten this one.
async fn keep_in_touch(
    endpoint: Endpoint,
    presence: Arc<Presence>,
    device: DeviceId,
    address: EndpointAddr,
) {
    let mut pause = FIRST_PAUSE;
    loop {
        let dialled = tokio::time::timeout(DIAL, endpoint.connect(address.clone(), ALPN)).await;
        if let Ok(Ok(connection)) = dialled {
            let online = presence.connected(device, &connection);
            let closed = connection.closed().await;
            drop(online);
            if presence.forgot_us(device, &closed) {
                return;
            }
            pause = FIRST_PAUSE;
        }
        tokio::time::sleep(pause).await;
        pause = (pause * 2).min(LONGEST_PAUSE);
    }
}
