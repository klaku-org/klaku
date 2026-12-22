//! Which paired devices are online.
//!
//! Each device holds a connection open to every device it is paired with,
//! dialling again with a growing pause while one cannot be reached. A
//! device is online while at least one connection to it is open, in
//! either direction, so a device that comes back is seen as soon as it
//! dials, without waiting for this one's next try.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use iroh::endpoint::{Connection, VarInt};
use iroh::protocol::{AcceptError, ProtocolHandler};
use iroh::{Endpoint, EndpointAddr};
use tokio::sync::watch;
use tokio::task::JoinHandle;

use crate::DeviceId;
use crate::store::Store;

/// What this connection is for, and which version of it.
pub const ALPN: &[u8] = b"klaku/presence/1";

/// Said to a device this one has not paired with.
const UNKNOWN: VarInt = VarInt::from_u32(1);

/// How long a dial may take before the device counts as unreachable.
const DIAL: Duration = Duration::from_secs(15);

/// The pause after the first failed dial, doubled after each one after.
const FIRST_PAUSE: Duration = Duration::from_secs(2);

/// The longest pause between dials to a device that cannot be reached.
const LONGEST_PAUSE: Duration = Duration::from_secs(60);

/// How many connections are open to each device.
pub struct Presence {
    open: Mutex<HashMap<DeviceId, usize>>,
    changed: watch::Sender<()>,
}

impl Presence {
    /// Starts with nobody online, saying on `changed` whenever that
    /// changes.
    pub fn new(changed: watch::Sender<()>) -> Arc<Presence> {
        Arc::new(Presence {
            open: Mutex::default(),
            changed,
        })
    }

    /// Whether a connection to `device` is open.
    pub fn is_online(&self, device: DeviceId) -> bool {
        self.lock().get(&device).is_some_and(|open| *open > 0)
    }

    /// Counts a connection to `device` as open until the returned guard is
    /// dropped.
    fn connected(self: &Arc<Self>, device: DeviceId) -> Online {
        *self.lock().entry(device).or_default() += 1;
        self.changed.send_replace(());
        Online {
            presence: Arc::clone(self),
            device,
        }
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<DeviceId, usize>> {
        self.open.lock().expect("presence is not poisoned")
    }
}

/// One open connection to a device, counted until dropped.
struct Online {
    presence: Arc<Presence>,
    device: DeviceId,
}

impl Drop for Online {
    fn drop(&mut self) {
        let mut open = self.presence.lock();
        if let Some(count) = open.get_mut(&self.device) {
            *count -= 1;
            if *count == 0 {
                open.remove(&self.device);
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
        let _online = self.presence.connected(device);
        connection.closed().await;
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
        let mut tasks = self.tasks.lock().expect("the tasks are not poisoned");
        if tasks.get(&device).is_some_and(|task| !task.is_finished()) {
            return;
        }
        let endpoint = self.endpoint.clone();
        let presence = Arc::clone(&self.presence);
        let task = tokio::spawn(keep_in_touch(endpoint, presence, device, address));
        tasks.insert(device, task);
    }

    /// Stops every task.
    pub fn stop(&self) {
        for (_, task) in self.tasks.lock().expect("the tasks are not poisoned").drain() {
            task.abort();
        }
    }
}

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
            let _online = presence.connected(device);
            connection.closed().await;
            pause = FIRST_PAUSE;
        }
        tokio::time::sleep(pause).await;
        pause = (pause * 2).min(LONGEST_PAUSE);
    }
}
