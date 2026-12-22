//! Step definitions for `tests/identity.feature`.

mod harness;

use cucumber::{World, given, then, when};
use harness::is_built;
use klaku_connectd::{DeviceId, Error, Relays, Service, key_path};
use tempfile::TempDir;

#[derive(Debug, Default, World)]
struct IdentityWorld {
    /// The state folder a service was opened on, kept so it can be
    /// opened again and so its key can be looked at.
    state: Option<TempDir>,
    /// The services holding state open, kept so a scenario can close one
    /// before opening another on the same state.
    first: Option<Service>,
    second: Option<Service>,
    /// A second state folder, for the scenario that opens somewhere
    /// else.
    elsewhere: Option<TempDir>,
    /// Which device the first service said it was.
    was: Option<DeviceId>,
    /// Which device the second service said it was, or why it would not
    /// open.
    now: Option<Result<DeviceId, Error>>,
}

impl IdentityWorld {
    /// Opens a service on `state`, keeping both what it said it was and
    /// the service itself, which holds the state open until it is closed.
    async fn open(state: &TempDir) -> (Result<DeviceId, Error>, Option<Service>) {
        match Service::open_with(state.path().to_path_buf(), Relays::None).await {
            Ok(service) => (Ok(service.device_id()), Some(service)),
            Err(error) => (Err(error), None),
        }
    }

    fn state(&self) -> &TempDir {
        self.state.as_ref().expect("no service was opened")
    }

    fn now(&self) -> &Result<DeviceId, Error> {
        self.now.as_ref().expect("no second service was opened")
    }
}

#[given("a service was opened somewhere new")]
#[when("a service is opened somewhere new")]
async fn opened_somewhere_new(world: &mut IdentityWorld) {
    let state = TempDir::new().expect("a state folder");
    let (was, service) = IdentityWorld::open(&state).await;
    world.was = Some(was.expect("the service opens"));
    world.first = service;
    world.state = Some(state);
}

#[when("a service is opened on the same state again")]
async fn opened_on_the_same_state(world: &mut IdentityWorld) {
    // Closed before it is opened again: a service holds what it keeps, so
    // two on one state folder is a different question and not this one.
    if let Some(service) = world.first.take() {
        service.close().await;
    }
    let state = world.state.take().expect("no service was opened");
    let (now, service) = IdentityWorld::open(&state).await;
    world.now = Some(now);
    world.first = service;
    world.state = Some(state);
}

#[when("a service is opened somewhere else")]
async fn opened_somewhere_else(world: &mut IdentityWorld) {
    let state = TempDir::new().expect("another state folder");
    let (now, service) = IdentityWorld::open(&state).await;
    world.now = Some(now);
    world.second = service;
    world.elsewhere = Some(state);
}

#[given("its key has been damaged")]
fn key_has_been_damaged(world: &mut IdentityWorld) {
    // Two bytes where thirty-two belong: a file that is there, and is not
    // a key.
    std::fs::write(key_path(world.state().path()), b"no").expect("the key is damaged");
}

#[then("it says which device it is")]
fn says_which_device(world: &mut IdentityWorld) {
    let DeviceId(bytes) = world.was.expect("no service was opened");
    assert_ne!(bytes, [0; 32], "it says it is nobody");
}

#[then("it is the same device as before")]
fn same_device_as_before(world: &mut IdentityWorld) {
    let before = world.was.expect("no service was opened");
    match world.now() {
        Ok(now) => assert_eq!(*now, before, "it opened as a different device"),
        Err(error) => panic!("it would not open again: {error}"),
    }
}

#[then("it is a different device")]
fn a_different_device(world: &mut IdentityWorld) {
    let before = world.was.expect("no service was opened");
    match world.now() {
        Ok(now) => assert_ne!(*now, before, "it opened as the same device"),
        Err(error) => panic!("it would not open: {error}"),
    }
}

#[then("a key is kept in its state")]
fn a_key_is_kept(world: &mut IdentityWorld) {
    let path = key_path(world.state().path());
    let key = std::fs::read(&path).expect("the key is there");
    assert_eq!(key.len(), 32, "the key at {path:?} is not a key");
}

#[cfg(unix)]
#[then("only its owner can read the key")]
fn only_its_owner_can_read(world: &mut IdentityWorld) {
    use std::os::unix::fs::PermissionsExt;

    let path = key_path(world.state().path());
    let mode = std::fs::metadata(&path)
        .expect("the key is there")
        .permissions()
        .mode();
    assert_eq!(
        mode & 0o077,
        0,
        "{path:?} can be read by someone other than its owner: {mode:o}"
    );
}

#[then("it refuses to open")]
fn refuses_to_open(world: &mut IdentityWorld) {
    match world.now() {
        Err(Error::InvalidKey(_)) => {}
        other => panic!("it opened anyway, or for another reason: {other:?}"),
    }
}

#[then("the damaged key is still there")]
fn damaged_key_still_there(world: &mut IdentityWorld) {
    let path = key_path(world.state().path());
    let key = std::fs::read(&path).expect("the key is there");
    assert_eq!(key, b"no", "the damaged key was replaced");
}

#[tokio::main]
async fn main() {
    IdentityWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/identity.feature", |_, _, scenario| is_built(scenario))
        .await;
}
