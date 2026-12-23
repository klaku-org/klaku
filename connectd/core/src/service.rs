use std::collections::HashSet;
use std::net::SocketAddr;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use futures::stream::{self, BoxStream, StreamExt};
use iroh::endpoint::Connection;
use iroh::protocol::{AcceptError, ProtocolHandler, Router};
use iroh::{Endpoint, EndpointAddr, SecretKey};
use tokio::sync::{broadcast, mpsc, watch};
use tokio::task::JoinHandle;

use crate::pairing::{self, Introduction, Invitations};
use crate::presence::{self, KeepingInTouch, Presence};
use crate::store::Store;
use crate::streams::{self, Link, Listeners, Protocol};
use crate::{Device, DeviceId, Error, Ping, Relays, Result, Ticket, identity, ping};

/// One device's connection service: its identity, the devices it has
/// paired with, and which of them are online.
///
/// Streams answer at once with what is known, then again on each change.
/// They are boxed and `'static` so a caller can keep one after the call
/// that made it returns.
pub struct Service {
    /// This device's key: its name to every other device, and what Iroh
    /// dials.
    key: SecretKey,
    endpoint: Endpoint,
    relays: Relays,
    /// Behind a lock because the handlers answering other devices write to
    /// it while whoever is watching the devices reads.
    store: Arc<Mutex<Store>>,
    /// Word that the devices, or which of them are online, have changed.
    changed: watch::Sender<()>,
    presence: Arc<Presence>,
    invitations: Arc<Invitations>,
    listeners: Arc<Listeners>,
    keeping_in_touch: Arc<KeepingInTouch>,
    /// Starts keeping in touch with each device as it is paired with.
    pairing_watch: JoinHandle<()>,
    /// Forgets each device that has forgotten this one.
    forgetting: JoinHandle<()>,
    /// The devices that have forgotten this one, as each does.
    forgotten: broadcast::Sender<Device>,
    /// Listening, and handing each connection to whatever claims its
    /// protocol. Held so it lives as long as the service.
    router: Router,
}

impl Service {
    /// Opens the service whose state lives in `dir`, creating it the first
    /// time, and starts listening through the hosted relays.
    pub async fn open(dir: PathBuf) -> Result<Service> {
        Service::open_with(dir, Relays::default()).await
    }

    /// Opens the service, listening through `relays`.
    ///
    /// Fails rather than starting afresh if the state is there but cannot
    /// be read: a device that quietly becomes a different device leaves
    /// every device paired with it trusting one that no longer exists.
    pub async fn open_with(dir: PathBuf, relays: Relays) -> Result<Service> {
        std::fs::create_dir_all(&dir)?;
        let key = identity::open(&dir)?;
        let store = Arc::new(Mutex::new(Store::open(&dir)?));
        let endpoint = relays
            .builder()
            .secret_key(key.clone())
            .bind()
            .await
            .map_err(|error| Error::NotListening(error.to_string()))?;
        let (changed, _) = watch::channel(());
        let (forgot_us, forgetters) = mpsc::unbounded_channel();
        let (forgotten, _) = broadcast::channel(16);
        let presence = Presence::new(changed.clone(), forgot_us);
        let settling = Arc::new(Mutex::new(HashSet::new()));
        let invitations = Arc::new(Invitations::default());
        let listeners = Arc::new(Listeners::default());
        let keeping_in_touch = Arc::new(KeepingInTouch::new(
            endpoint.clone(),
            Arc::clone(&presence),
        ));
        let router = Router::builder(endpoint.clone())
            .accept(
                pairing::ALPN,
                Pairings {
                    store: Arc::clone(&store),
                    invitations: Arc::clone(&invitations),
                    endpoint: endpoint.clone(),
                    changed: changed.clone(),
                    settling: Arc::clone(&settling),
                },
            )
            .accept(
                presence::ALPN,
                presence::Answering {
                    store: Arc::clone(&store),
                    presence: Arc::clone(&presence),
                },
            )
            .accept(
                streams::ALPN,
                streams::Answering {
                    store: Arc::clone(&store),
                    listeners: Arc::clone(&listeners),
                },
            )
            .accept(
                ping::ALPN,
                ping::Answering {
                    store: Arc::clone(&store),
                },
            )
            .spawn();
        let pairing_watch = tokio::spawn(keep_in_touch_with_everyone(
            Arc::clone(&store),
            Arc::clone(&keeping_in_touch),
            settling,
            changed.subscribe(),
        ));
        let forgetting = tokio::spawn(forget_whoever_forgets_us(
            Arc::clone(&store),
            Arc::clone(&keeping_in_touch),
            Arc::clone(&presence),
            changed.clone(),
            forgotten.clone(),
            forgetters,
        ));
        Ok(Service {
            key,
            endpoint,
            relays,
            store,
            changed,
            presence,
            invitations,
            listeners,
            keeping_in_touch,
            pairing_watch,
            forgetting,
            forgotten,
            router,
        })
    }

    /// Which device this is.
    pub fn device_id(&self) -> DeviceId {
        self.key.public().into()
    }

    /// Which device the endpoint is actually listening as.
    ///
    /// Read back off the endpoint rather than off the key, so a test can
    /// ask whether the two agree.
    pub fn listening_as(&self) -> DeviceId {
        self.endpoint.id().into()
    }

    /// The addresses this device is listening at on its own network.
    pub fn addresses(&self) -> Vec<SocketAddr> {
        self.endpoint.bound_sockets()
    }

    /// Which relays this service was opened with.
    pub fn relays(&self) -> Relays {
        self.relays
    }

    /// What this device calls itself, which every device it pairs with
    /// will show.
    pub fn device_name(&self) -> Result<String> {
        locked(&self.store).device_name()
    }

    /// Whether someone has chosen what this device calls itself, rather
    /// than it going by the machine's name.
    pub fn has_chosen_name(&self) -> Result<bool> {
        locked(&self.store).has_chosen_name()
    }

    /// Chooses what this device calls itself.
    pub fn set_device_name(&self, name: &str) -> Result<()> {
        locked(&self.store).set_device_name(name)
    }

    /// The devices this one has paired with, and whether each is online,
    /// at once and again whenever either changes.
    pub fn devices(&self) -> BoxStream<'static, Result<Vec<Device>>> {
        let store = Arc::clone(&self.store);
        let presence = Arc::clone(&self.presence);
        let mut changes = self.changed.subscribe();
        changes.mark_unchanged();
        stream::once(async {})
            .chain(stream::unfold(changes, |mut changes| async move {
                changes.changed().await.ok().map(|()| ((), changes))
            }))
            .map(move |()| {
                let mut devices = locked(&store).devices()?;
                for device in &mut devices {
                    device.online = presence.is_online(device.id);
                }
                Ok(devices)
            })
            .boxed()
    }

    /// Makes an invitation another device can pair with, good for ten
    /// minutes and for one pairing.
    pub async fn invite(&self) -> Result<Ticket> {
        self.invite_for(pairing::LIFETIME).await
    }

    /// Makes an invitation good for `lifetime` and for one pairing.
    pub async fn invite_for(&self, lifetime: Duration) -> Result<Ticket> {
        let secret = self.invitations.open(lifetime);
        pairing::ticket(self.endpoint.addr(), secret)
    }

    /// Pairs with the device that made `ticket`.
    ///
    /// Returns once both devices have written each other down. The device
    /// itself arrives on [`Service::devices`].
    pub async fn pair(&self, ticket: Ticket) -> Result<()> {
        let about = introduction(&self.store, &self.endpoint)?;
        pairing::dial(&self.endpoint, &ticket, about, |met| remember(&self.store, met)).await?;
        self.changed.send_replace(());
        Ok(())
    }

    /// Forgets `device`: stops keeping in touch with it, and closes every
    /// connection to it saying this device has not paired with it, which
    /// it takes as being forgotten. A device offline now hears the same
    /// when it next dials. Pairing with it again takes a new invitation.
    pub fn forget(&self, device: DeviceId) -> Result<()> {
        locked(&self.store)
            .forget(device)?
            .ok_or(Error::UnknownDevice(device))?;
        self.keeping_in_touch.stop(device);
        self.presence.close(device);
        self.changed.send_replace(());
        Ok(())
    }

    /// Each device that forgets this one, as it was known, once this
    /// device has forgotten it too.
    pub fn forgotten(&self) -> BoxStream<'static, Device> {
        stream::unfold(self.forgotten.subscribe(), |mut forgotten| async move {
            loop {
                match forgotten.recv().await {
                    Ok(device) => return Some((device, forgotten)),
                    Err(broadcast::error::RecvError::Lagged(_)) => continue,
                    Err(broadcast::error::RecvError::Closed) => return None,
                }
            }
        })
        .boxed()
    }

    /// Pings a paired device, and says how long the answer took and the
    /// way it came.
    pub async fn ping(&self, device: DeviceId) -> Result<Ping> {
        let address = address_of(&self.store, device)?.ok_or(Error::UnknownDevice(device))?;
        ping::ping(&self.endpoint, device, address).await
    }

    /// Opens a stream to the app listening for `protocol` on `device`.
    ///
    /// The other device answers only once something is written: a stream
    /// nobody listens for, or to a device that has not paired with this
    /// one, is closed when it is first read.
    pub async fn open_stream(&self, device: DeviceId, protocol: &Protocol) -> Result<Link> {
        let address = address_of(&self.store, device)?.ok_or(Error::UnknownDevice(device))?;
        streams::open(&self.endpoint, device, address, protocol).await
    }

    /// Listens for streams to `protocol` from paired devices, replacing
    /// whoever listened for it before, until the receiver is dropped.
    pub fn listen(&self, protocol: Protocol) -> mpsc::Receiver<Link> {
        self.listeners.listen(protocol)
    }

    /// Stops listening and keeping in touch.
    pub async fn close(&self) {
        self.pairing_watch.abort();
        self.forgetting.abort();
        self.keeping_in_touch.stop_all();
        self.router.shutdown().await.ok();
        self.endpoint.close().await;
    }
}

/// Answers devices pairing with this one.
#[derive(Clone)]
struct Pairings {
    store: Arc<Mutex<Store>>,
    invitations: Arc<Invitations>,
    endpoint: Endpoint,
    changed: watch::Sender<()>,
    /// The devices being paired with now, not yet kept in touch with.
    settling: Arc<Mutex<HashSet<DeviceId>>>,
}

impl std::fmt::Debug for Pairings {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Pairings")
    }
}

impl ProtocolHandler for Pairings {
    async fn accept(&self, connection: Connection) -> std::result::Result<(), AcceptError> {
        // The device is kept in touch with only once the pairing has
        // finished, which is once it has written this one down: dialled any
        // sooner, it would refuse this device as a stranger, and that reads
        // as having been forgotten.
        let mut met_id = None;
        let about = || introduction(&self.store, &self.endpoint);
        let remembered = |met: &pairing::Met| {
            met_id = Some(met.id);
            locked_set(&self.settling).insert(met.id);
            remember(&self.store, met)
        };
        let served = pairing::serve(connection, &self.invitations, about, remembered).await;
        if let Some(id) = met_id {
            locked_set(&self.settling).remove(&id);
            self.changed.send_replace(());
        }
        served.map_err(AcceptError::from_err)?;
        Ok(())
    }
}

/// Keeps in touch with every paired device, starting with each as its
/// pairing finishes, until aborted.
async fn keep_in_touch_with_everyone(
    store: Arc<Mutex<Store>>,
    keeping_in_touch: Arc<KeepingInTouch>,
    settling: Arc<Mutex<HashSet<DeviceId>>>,
    mut changes: watch::Receiver<()>,
) {
    loop {
        let devices = locked(&store).devices().unwrap_or_default();
        for device in devices {
            if locked_set(&settling).contains(&device.id) {
                continue;
            }
            if let Ok(Some(address)) = address_of(&store, device.id) {
                keeping_in_touch.start(device.id, address);
            }
        }
        if changes.changed().await.is_err() {
            return;
        }
    }
}

/// Forgets each device that says it has forgotten this one, and tells
/// whoever is watching, until aborted.
async fn forget_whoever_forgets_us(
    store: Arc<Mutex<Store>>,
    keeping_in_touch: Arc<KeepingInTouch>,
    presence: Arc<Presence>,
    changed: watch::Sender<()>,
    forgotten: broadcast::Sender<Device>,
    mut forgetters: mpsc::UnboundedReceiver<DeviceId>,
) {
    while let Some(id) = forgetters.recv().await {
        let Ok(Some(device)) = locked(&store).forget(id) else {
            continue;
        };
        keeping_in_touch.stop(id);
        presence.close(id);
        changed.send_replace(());
        forgotten.send(device).ok();
    }
}

/// What this device says about itself when it meets another.
fn introduction(store: &Mutex<Store>, endpoint: &Endpoint) -> Result<Introduction> {
    Ok(Introduction {
        name: locked(store).device_name()?,
        address: endpoint.addr(),
    })
}

/// Writes down a device met by pairing.
fn remember(store: &Mutex<Store>, met: &pairing::Met) -> Result<()> {
    let address =
        postcard::to_stdvec(&met.address).map_err(|error| Error::Unreadable(error.to_string()))?;
    locked(store).remember(met.id, &met.name, &address)
}

/// Where `device` was last known to be, or nothing if this device has not
/// paired with it.
///
/// An address that cannot be read still names the device, which is enough
/// to look it up when the service has somewhere to look.
fn address_of(store: &Mutex<Store>, device: DeviceId) -> Result<Option<EndpointAddr>> {
    let Some(kept) = locked(store).address_of(device)? else {
        return Ok(None);
    };
    let id = iroh::EndpointId::from_bytes(&device.0)
        .map_err(|error| Error::Unreadable(error.to_string()))?;
    Ok(Some(
        postcard::from_bytes(&kept).unwrap_or_else(|_| EndpointAddr::new(id)),
    ))
}

fn locked(store: &Mutex<Store>) -> std::sync::MutexGuard<'_, Store> {
    store.lock().expect("the store is not poisoned")
}

fn locked_set(set: &Mutex<HashSet<DeviceId>>) -> std::sync::MutexGuard<'_, HashSet<DeviceId>> {
    set.lock().expect("the settling devices are not poisoned")
}

impl std::fmt::Debug for Service {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Service")
            .field("device", &self.device_id())
            .finish()
    }
}
