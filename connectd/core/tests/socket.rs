//! Step definitions for `tests/socket.feature`.

mod harness;

use std::path::PathBuf;
use std::sync::Arc;

use cucumber::{World, given, then, when};
use harness::{PATIENCE, TestDevice, is_built};
use klaku_connectd::socket::{self, Callers, SameUser};
use serde_json::{Value, json};
use tempfile::TempDir;
use tokio::io::{AsyncBufReadExt, AsyncReadExt, AsyncWriteExt, BufReader};
use tokio::net::UnixStream;
use tokio::net::unix::{OwnedReadHalf, OwnedWriteHalf};
use tokio::task::JoinHandle;

/// A device serving its socket in a folder of its own.
struct Serving {
    device: Arc<TestDevice>,
    path: PathBuf,
    task: JoinHandle<()>,
    _folder: TempDir,
}

impl Serving {
    async fn start(callers: Arc<dyn Callers>) -> Serving {
        let device = Arc::new(TestDevice::new().await);
        let folder = TempDir::new().expect("a socket folder");
        let path = folder.path().join("connect");
        let listener = socket::bind_file(&path).await.expect("the socket binds");
        let task = tokio::spawn(socket::serve(
            Arc::clone(&device.service),
            listener,
            callers,
        ));
        Serving {
            device,
            path,
            task,
            _folder: folder,
        }
    }

    async fn client(&self, app: &str) -> Client {
        Client::control(&self.path, app).await
    }
}

impl Drop for Serving {
    fn drop(&mut self) {
        self.task.abort();
    }
}

impl std::fmt::Debug for Serving {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Serving").field("path", &self.path).finish()
    }
}

/// Allows nobody.
struct Nobody;

impl Callers for Nobody {
    fn allows(&self, _uid: u32) -> bool {
        false
    }
}

/// A client's connection to a socket: lines each way.
struct Client {
    reading: BufReader<OwnedReadHalf>,
    writing: OwnedWriteHalf,
    next_id: u64,
    /// Events read while waiting for an answer.
    events: Vec<Value>,
}

impl Client {
    async fn connect(path: &PathBuf, first: Value) -> Client {
        let stream = UnixStream::connect(path).await.expect("the socket answers");
        let (reading, writing) = stream.into_split();
        let mut client = Client {
            reading: BufReader::new(reading),
            writing,
            next_id: 1,
            events: Vec::new(),
        };
        client.send(&first).await;
        client
    }

    async fn control(path: &PathBuf, app: &str) -> Client {
        Client::connect(path, json!({ "control": { "app": app } })).await
    }

    async fn send(&mut self, value: &Value) {
        let mut line = value.to_string();
        line.push('\n');
        self.writing
            .write_all(line.as_bytes())
            .await
            .expect("the line is sent");
    }

    /// The next line, or nothing once the connection has closed.
    async fn line(&mut self) -> Option<Value> {
        let mut line = String::new();
        let read = tokio::time::timeout(PATIENCE, self.reading.read_line(&mut line))
            .await
            .expect("a line in time")
            .expect("the line can be read");
        (read > 0).then(|| serde_json::from_str(&line).expect("the line is JSON"))
    }

    /// Calls `call` with `arguments`, and returns its answer, keeping any
    /// events that arrive first.
    async fn call(&mut self, call: &str, arguments: Value) -> Value {
        let id = self.next_id;
        self.next_id += 1;
        let mut request = arguments;
        request["id"] = json!(id);
        request["call"] = json!(call);
        self.send(&request).await;
        loop {
            let line = self.line().await.expect("the connection stays open");
            if line["id"] == json!(id) {
                if let Some(error) = line.get("error") {
                    panic!("{call} failed: {error}");
                }
                return line["ok"].clone();
            }
            self.events.push(line);
        }
    }

    /// Waits for an event that `wanted` accepts.
    async fn event(&mut self, wanted: impl Fn(&Value) -> bool) -> Value {
        if let Some(at) = self.events.iter().position(&wanted) {
            return self.events.remove(at);
        }
        loop {
            let line = self.line().await.expect("the connection stays open");
            if wanted(&line) {
                return line;
            }
        }
    }
}

#[derive(Debug, Default, World)]
struct SocketWorld {
    first: Option<Serving>,
    second: Option<Serving>,
    /// What the last question was answered, or nothing if it was not.
    answer: Option<Option<Value>>,
    /// The bytes heard back over a stream.
    heard: Option<Vec<u8>>,
    /// A client left watching the devices.
    watcher: Option<Client>,
}

impl SocketWorld {
    fn first(&self) -> &Serving {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &Serving {
        self.second.as_ref().expect("there is no second device")
    }
}

impl std::fmt::Debug for Client {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("Client")
    }
}

#[given("a device serving its socket")]
async fn a_device_serving(world: &mut SocketWorld) {
    world.first = Some(Serving::start(Arc::new(SameUser)).await);
}

#[given("another device serving its socket")]
async fn another_device_serving(world: &mut SocketWorld) {
    world.second = Some(Serving::start(Arc::new(SameUser)).await);
}

#[given("a device serving its socket to nobody")]
async fn a_device_serving_nobody(world: &mut SocketWorld) {
    world.first = Some(Serving::start(Arc::new(Nobody)).await);
}

#[given("two paired devices serving their sockets")]
async fn two_paired_serving(world: &mut SocketWorld) {
    let first = Serving::start(Arc::new(SameUser)).await;
    let second = Serving::start(Arc::new(SameUser)).await;
    second.device.pair_with(&first.device).await;
    world.first = Some(first);
    world.second = Some(second);
}

#[when("a client asks which device it is")]
async fn client_asks_device(world: &mut SocketWorld) {
    // Written by hand, since a service that does not allow the caller
    // closes the connection, and writing to it may then fail.
    let stream = UnixStream::connect(&world.first().path)
        .await
        .expect("the socket answers");
    let (reading, mut writing) = stream.into_split();
    let lines = "{\"control\":{\"app\":\"files\"}}\n{\"id\":1,\"call\":\"device\"}\n";
    let _ = writing.write_all(lines.as_bytes()).await;
    let mut line = String::new();
    let read = tokio::time::timeout(PATIENCE, BufReader::new(reading).read_line(&mut line))
        .await
        .expect("an answer or a close in time");
    world.answer = Some(match read {
        Ok(read) if read > 0 => Some(serde_json::from_str(&line).expect("the line is JSON")),
        _ => None,
    });
}

#[when("a client of the second pairs with an invitation a client of the first asked for")]
async fn clients_pair(world: &mut SocketWorld) {
    let mut first = world.first().client("connect").await;
    let invitation = first.call("invite", json!({})).await;
    let mut second = world.second().client("connect").await;
    second
        .call("pair", json!({ "ticket": invitation["ticket"] }))
        .await;
}

#[given("a client of the second is watching the devices, which show the first online")]
async fn second_client_watches(world: &mut SocketWorld) {
    let wanted = world.first().device.id().to_string();
    let mut client = world.second().client("connect").await;
    client.call("watch_devices", json!({})).await;
    client
        .event(|event| {
            event["devices"].as_array().is_some_and(|devices| {
                devices
                    .iter()
                    .any(|device| device["id"] == wanted && device["online"] == true)
            })
        })
        .await;
    world.watcher = Some(client);
}

#[when("a client of the first forgets the second")]
async fn first_client_forgets_second(world: &mut SocketWorld) {
    let second = world.second().device.id().to_string();
    let mut client = world.first().client("connect").await;
    world.answer = Some(Some(client.call("forget", json!({ "device": second })).await));
}

#[then("the client of the second hears that the first forgot it")]
async fn second_client_hears(world: &mut SocketWorld) {
    let wanted = world.first().device.id().to_string();
    let watcher = world.watcher.as_mut().expect("a client is watching");
    watcher
        .event(|event| event["event"] == "forgotten" && event["device"]["id"] == wanted)
        .await;
}

#[then("a client of the first watching the devices sees the second")]
async fn first_client_sees_second(world: &mut SocketWorld) {
    let wanted = world.second().device.id().to_string();
    let mut client = world.first().client("connect").await;
    client.call("watch_devices", json!({})).await;
    client
        .event(|event| {
            event["event"] == "devices"
                && event["devices"]
                    .as_array()
                    .is_some_and(|devices| devices.iter().any(|device| device["id"] == wanted))
        })
        .await;
}

#[then("a client of the second watching the devices sees the first online")]
async fn second_client_sees_first_online(world: &mut SocketWorld) {
    let wanted = world.first().device.id().to_string();
    let mut client = world.second().client("connect").await;
    client.call("watch_devices", json!({})).await;
    client
        .event(|event| {
            event["devices"].as_array().is_some_and(|devices| {
                devices
                    .iter()
                    .any(|device| device["id"] == wanted && device["online"] == true)
            })
        })
        .await;
}

#[when("a client of the second pings the first")]
async fn client_pings(world: &mut SocketWorld) {
    let first = world.first().device.id().to_string();
    let mut client = world.second().client("connect").await;
    world.answer = Some(Some(client.call("ping", json!({ "device": first })).await));
}

#[given(expr = "a {string} client of the first is listening for {string} and echoes")]
async fn client_listens(world: &mut SocketWorld, app: String, protocol: String) {
    let path = world.first().path.clone();
    let mut client = world.first().client(&app).await;
    client.call("listen", json!({ "protocol": protocol })).await;
    tokio::spawn(async move {
        let incoming = client.event(|event| event["event"] == "incoming").await;
        let mut stream = Client::connect(&path, json!({ "claim": { "stream": incoming["stream"] } })).await;
        let answer = stream.line().await.expect("the claim is answered");
        assert_eq!(answer, json!({ "ok": true }), "the claim failed");
        let mut said = Vec::new();
        stream.reading.read_to_end(&mut said).await.expect("it can read");
        stream.writing.write_all(&said).await.expect("it can write");
        stream.writing.shutdown().await.expect("it can finish");
        // Kept open until the other side has read the echo.
        let _ = stream.reading.read_u8().await;
        drop(client);
    });
}

#[when(expr = "a {string} client of the second opens a stream to {string} on the first and says {string}")]
async fn client_opens(world: &mut SocketWorld, app: String, protocol: String, said: String) {
    let first = world.first().device.id().to_string();
    let path = world.second().path.clone();
    let mut stream = Client::connect(
        &path,
        json!({ "open": { "app": app, "device": first, "protocol": protocol } }),
    )
    .await;
    let answer = stream.line().await.expect("the open is answered");
    assert_eq!(answer, json!({ "ok": true }), "the stream did not open");
    stream.writing.write_all(said.as_bytes()).await.expect("it can write");
    stream.writing.shutdown().await.expect("it can finish");
    let mut heard = Vec::new();
    tokio::time::timeout(PATIENCE, stream.reading.read_to_end(&mut heard))
        .await
        .expect("it heard back in time")
        .expect("it can read");
    world.heard = Some(heard);
}

#[then("it is told the device's id and name")]
fn told_id_and_name(world: &mut SocketWorld) {
    let answer = world.answer.clone().flatten().expect("it was answered");
    let wanted = world.first().device.id().to_string();
    assert_eq!(answer["ok"]["id"], json!(wanted), "it was told {answer}");
    assert!(answer["ok"]["name"].is_string(), "it was told {answer}");
}

#[then("it is told how long the ping took and that it came directly")]
fn told_ping(world: &mut SocketWorld) {
    let answer = world.answer.clone().flatten().expect("it was answered");
    assert!(answer["round_trip_ms"].as_f64().is_some_and(|ms| ms > 0.0), "it was told {answer}");
    assert_eq!(answer["path"], "direct", "it was told {answer}");
}

#[then(expr = "it hears back {string}")]
fn hears_back(world: &mut SocketWorld, said: String) {
    let heard = world.heard.clone().expect("nothing was heard");
    assert_eq!(String::from_utf8_lossy(&heard), said);
}

#[then("the connection is closed without an answer")]
fn closed_without_answer(world: &mut SocketWorld) {
    let answer = world.answer.clone().expect("nothing was asked");
    assert!(answer.is_none(), "it was answered: {answer:?}");
}

#[tokio::main]
async fn main() {
    SocketWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/socket.feature", |_, _, scenario| is_built(scenario))
        .await;
}
