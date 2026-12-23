//! The local socket every Klaku app on this device reaches the service
//! through.
//!
//! Each connection's first line, in JSON, says what it is for:
//!
//! - `{"control": {"app": "files"}}`: requests and events, a JSON object a
//!   line each way. A request is `{"id": 1, "call": "invite", ...}`, and its
//!   answer `{"id": 1, "ok": ...}` or `{"id": 1, "error": "..."}`. Events
//!   are `{"event": "devices", "devices": [...]}` and `{"event":
//!   "forgotten", "device": {...}}`, a device that forgot this one, after
//!   `watch_devices`, and `{"event": "incoming", "protocol": "echo/1",
//!   "device": "...", "stream": "..."}`, after `listen`.
//! - `{"open": {"app": "files", "device": "...", "protocol": "echo/1"}}`:
//!   a stream to that app's protocol on a paired device.
//! - `{"claim": {"stream": "..."}}`: an incoming stream an event announced.
//!
//! A stream's connection is answered with one line, `{"ok": true}` or
//! `{"error": "..."}`, and after that carries only the stream's bytes, so
//! one connection is one stream and nothing needs multiplexing. The calls
//! are `device`, `set_name` (`name`), `watch_devices`, `invite`
//! (`seconds`, optional), `pair` (`ticket`), `ping` (`device`), `forget`
//! (`device`) and `listen` (`protocol`).

use std::collections::HashMap;
use std::io;
use std::path::Path;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use data_encoding::HEXLOWER;
use futures::StreamExt;
use serde::Deserialize;
use serde_json::{Value, json};
use tokio::io::{
    AsyncBufRead, AsyncBufReadExt, AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt, BufReader,
};
use tokio::net::unix::OwnedWriteHalf;
use tokio::net::{UnixListener, UnixStream};
use tokio::sync::mpsc;
use tokio::task::JoinSet;

use crate::{Device, DeviceId, Error, Link, Path as Way, Protocol, Service};

/// How long a line may be.
const LONGEST_LINE: u64 = 64 * 1024;

/// How long an announced stream waits to be claimed before it is dropped.
const UNCLAIMED: Duration = Duration::from_secs(30);

/// Who may use the service.
pub trait Callers: Send + Sync + 'static {
    /// Whether the process running as `uid` may.
    fn allows(&self, uid: u32) -> bool;
}

/// Allows only processes of the user the service runs as.
pub struct SameUser;

impl Callers for SameUser {
    fn allows(&self, uid: u32) -> bool {
        // SAFETY: getuid takes nothing, cannot fail and touches no memory.
        uid == unsafe { libc::getuid() }
    }
}

/// Listens at `path`, a socket file, replacing one left by a service that
/// has gone, and failing if a service is still answering there.
pub async fn bind_file(path: &Path) -> io::Result<UnixListener> {
    if let Some(folder) = path.parent() {
        std::fs::create_dir_all(folder)?;
    }
    if path.exists() {
        if UnixStream::connect(path).await.is_ok() {
            return Err(io::Error::new(
                io::ErrorKind::AddrInUse,
                format!("a service is already listening at {}", path.display()),
            ));
        }
        std::fs::remove_file(path)?;
    }
    UnixListener::bind(path)
}

/// Listens at the abstract socket `name`, a socket with a name and no
/// file, which any process on the device can reach.
#[cfg(any(target_os = "linux", target_os = "android"))]
pub fn bind_abstract(name: &str) -> io::Result<UnixListener> {
    #[cfg(target_os = "android")]
    use std::os::android::net::SocketAddrExt;
    #[cfg(target_os = "linux")]
    use std::os::linux::net::SocketAddrExt;

    let address = std::os::unix::net::SocketAddr::from_abstract_name(name)?;
    let listener = std::os::unix::net::UnixListener::bind_addr(&address)?;
    listener.set_nonblocking(true)?;
    UnixListener::from_std(listener)
}

/// Answers every connection to `listener` from a caller `callers` allows,
/// until the task running it is dropped.
pub async fn serve(service: Arc<Service>, listener: UnixListener, callers: Arc<dyn Callers>) {
    let unclaimed = Arc::new(Unclaimed::default());
    loop {
        let Ok((stream, _)) = listener.accept().await else {
            continue;
        };
        let allowed = stream
            .peer_cred()
            .is_ok_and(|caller| callers.allows(caller.uid()));
        if !allowed {
            continue;
        }
        let service = Arc::clone(&service);
        let unclaimed = Arc::clone(&unclaimed);
        tokio::spawn(async move {
            if let Err(error) = answer(service, unclaimed, stream).await {
                tracing::debug!("a client's connection ended: {error}");
            }
        });
    }
}

/// What a connection is for, as its first line says.
#[derive(Deserialize)]
#[serde(rename_all = "snake_case")]
enum First {
    Control {
        app: String,
    },
    Open {
        app: String,
        device: String,
        protocol: String,
    },
    Claim {
        stream: String,
    },
}

/// A request on a control connection.
#[derive(Deserialize)]
struct Request {
    id: u64,
    #[serde(flatten)]
    call: Call,
}

#[derive(Deserialize)]
#[serde(tag = "call", rename_all = "snake_case")]
enum Call {
    Device,
    SetName { name: String },
    WatchDevices,
    Invite { seconds: Option<u64> },
    Pair { ticket: String },
    Ping { device: String },
    Forget { device: String },
    Listen { protocol: String },
}

/// Streams from other devices, announced and waiting to be claimed.
#[derive(Default)]
struct Unclaimed {
    links: Mutex<HashMap<String, Link>>,
}

impl Unclaimed {
    /// Keeps `link` until it is claimed or has waited too long, and says
    /// what it can be claimed as.
    fn keep(self: &Arc<Self>, link: Link) -> String {
        let token = HEXLOWER.encode(&rand::random::<[u8; 16]>());
        self.lock().insert(token.clone(), link);
        let unclaimed = Arc::clone(self);
        let forgetting = token.clone();
        tokio::spawn(async move {
            tokio::time::sleep(UNCLAIMED).await;
            unclaimed.lock().remove(&forgetting);
        });
        token
    }

    fn claim(&self, token: &str) -> Option<Link> {
        self.lock().remove(token)
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<String, Link>> {
        self.links.lock().expect("the unclaimed streams are not poisoned")
    }
}

async fn answer(service: Arc<Service>, unclaimed: Arc<Unclaimed>, stream: UnixStream) -> io::Result<()> {
    let (reading, mut writing) = stream.into_split();
    let mut reading = BufReader::new(reading);
    let Some(first) = read_line(&mut reading).await? else {
        return Ok(());
    };
    match serde_json::from_str::<First>(&first) {
        Ok(First::Control { app }) => control(service, unclaimed, app, reading, writing).await,
        Ok(First::Open {
            app,
            device,
            protocol,
        }) => {
            let opened = match parse_device(&device) {
                Ok(device) => {
                    let protocol = Protocol {
                        app,
                        name: protocol,
                    };
                    service
                        .open_stream(device, &protocol)
                        .await
                        .map_err(|error| error.to_string())
                }
                Err(error) => Err(error),
            };
            match opened {
                Ok(link) => {
                    write_line(&mut writing, &json!({ "ok": true })).await?;
                    splice(link, reading, writing).await
                }
                Err(error) => write_line(&mut writing, &json!({ "error": error })).await,
            }
        }
        Ok(First::Claim { stream }) => match unclaimed.claim(&stream) {
            Some(link) => {
                write_line(&mut writing, &json!({ "ok": true })).await?;
                splice(link, reading, writing).await
            }
            None => write_line(&mut writing, &json!({ "error": "no such stream" })).await,
        },
        Err(error) => write_line(&mut writing, &json!({ "error": error.to_string() })).await,
    }
}

/// Answers requests on a control connection until it closes, and stops
/// whatever it started then: its watches, and its listening.
async fn control(
    service: Arc<Service>,
    unclaimed: Arc<Unclaimed>,
    app: String,
    mut reading: BufReader<tokio::net::unix::OwnedReadHalf>,
    mut writing: OwnedWriteHalf,
) -> io::Result<()> {
    let (lines, mut sending) = mpsc::unbounded_channel::<Value>();
    let mut tasks = JoinSet::new();
    tasks.spawn(async move {
        while let Some(line) = sending.recv().await {
            if write_line(&mut writing, &line).await.is_err() {
                return;
            }
        }
    });
    while let Some(line) = read_line(&mut reading).await? {
        let request = match serde_json::from_str::<Request>(&line) {
            Ok(request) => request,
            Err(error) => {
                lines.send(json!({ "error": error.to_string() })).ok();
                continue;
            }
        };
        let id = request.id;
        match request.call {
            Call::WatchDevices => {
                let mut devices = service.devices();
                let events = lines.clone();
                tasks.spawn(async move {
                    while let Some(listed) = devices.next().await {
                        let Ok(listed) = listed else { continue };
                        let event = json!({
                            "event": "devices",
                            "devices": listed.iter().map(device_json).collect::<Vec<_>>(),
                        });
                        if events.send(event).is_err() {
                            return;
                        }
                    }
                });
                let mut forgotten = service.forgotten();
                let events = lines.clone();
                tasks.spawn(async move {
                    while let Some(device) = forgotten.next().await {
                        let event = json!({ "event": "forgotten", "device": device_json(&device) });
                        if events.send(event).is_err() {
                            return;
                        }
                    }
                });
                lines.send(json!({ "id": id, "ok": null })).ok();
            }
            Call::Listen { protocol } => {
                let mut links = service.listen(Protocol {
                    app: app.clone(),
                    name: protocol.clone(),
                });
                let events = lines.clone();
                let unclaimed = Arc::clone(&unclaimed);
                tasks.spawn(async move {
                    while let Some(link) = links.recv().await {
                        let device = link.device.to_string();
                        let token = unclaimed.keep(link);
                        let event = json!({
                            "event": "incoming",
                            "protocol": protocol,
                            "device": device,
                            "stream": token,
                        });
                        if events.send(event).is_err() {
                            return;
                        }
                    }
                });
                lines.send(json!({ "id": id, "ok": null })).ok();
            }
            call => {
                let service = Arc::clone(&service);
                let answers = lines.clone();
                tasks.spawn(async move {
                    let answer = match respond(&service, call).await {
                        Ok(value) => json!({ "id": id, "ok": value }),
                        Err(error) => json!({ "id": id, "error": error }),
                    };
                    answers.send(answer).ok();
                });
            }
        }
    }
    tasks.shutdown().await;
    Ok(())
}

/// Answers a call that is asked once and answered once.
async fn respond(service: &Service, call: Call) -> Result<Value, String> {
    let failed = |error: Error| error.to_string();
    match call {
        Call::Device => Ok(json!({
            "id": service.device_id().to_string(),
            "name": service.device_name().map_err(failed)?,
        })),
        Call::SetName { name } => {
            service.set_device_name(&name).map_err(failed)?;
            Ok(Value::Null)
        }
        Call::Invite { seconds } => {
            let ticket = match seconds {
                Some(seconds) => service.invite_for(Duration::from_secs(seconds)).await,
                None => service.invite().await,
            };
            Ok(json!({ "ticket": ticket.map_err(failed)?.0 }))
        }
        Call::Pair { ticket } => {
            service
                .pair(crate::Ticket(ticket))
                .await
                .map_err(failed)?;
            Ok(Value::Null)
        }
        Call::Ping { device } => {
            let ping = service.ping(parse_device(&device)?).await.map_err(failed)?;
            Ok(json!({
                "round_trip_ms": ping.round_trip.as_secs_f64() * 1000.0,
                "path": match ping.path {
                    Way::Direct => "direct",
                    Way::Relayed => "relayed",
                },
            }))
        }
        Call::Forget { device } => {
            service.forget(parse_device(&device)?).map_err(failed)?;
            Ok(Value::Null)
        }
        Call::WatchDevices | Call::Listen { .. } => unreachable!("answered by control"),
    }
}

fn device_json(device: &Device) -> Value {
    json!({
        "id": device.id.to_string(),
        "name": device.name,
        "online": device.online,
    })
}

fn parse_device(text: &str) -> Result<DeviceId, String> {
    text.parse()
        .map_err(|_| format!("not a device: {text:?}"))
}

/// Carries bytes both ways between a client's connection and `link` until
/// both directions have ended.
async fn splice(
    link: Link,
    mut reading: impl AsyncRead + Unpin,
    mut writing: impl AsyncWrite + Unpin,
) -> io::Result<()> {
    let Link {
        mut sending,
        mut receiving,
        connection,
        ..
    } = link;
    let outward = async {
        tokio::io::copy(&mut reading, &mut sending).await?;
        sending.finish().map_err(io::Error::other)?;
        io::Result::Ok(())
    };
    let inward = async {
        tokio::io::copy(&mut receiving, &mut writing).await?;
        writing.shutdown().await
    };
    let (outward, inward) = tokio::join!(outward, inward);
    // Closing only once the other device has stopped reading, so the last
    // bytes sent are not lost with the connection.
    let _ = sending.stopped().await;
    drop(connection);
    outward.and(inward)
}

async fn read_line(reading: &mut (impl AsyncBufRead + Unpin)) -> io::Result<Option<String>> {
    let mut line = String::new();
    let read = AsyncReadExt::take(&mut *reading, LONGEST_LINE)
        .read_line(&mut line)
        .await;
    match read? {
        0 => Ok(None),
        _ => Ok(Some(line)),
    }
}

async fn write_line(writing: &mut (impl AsyncWrite + Unpin), value: &Value) -> io::Result<()> {
    let mut line = value.to_string();
    line.push('\n');
    writing.write_all(line.as_bytes()).await
}
