//! Step definitions for `tests/endpoint.feature`.

mod harness;

use std::net::SocketAddr;

use cucumber::{World, given, then, when};
use harness::{TestDevice, is_built};
use klaku_connectd::{DeviceId, Relays, Service};

#[derive(Debug, Default, World)]
struct EndpointWorld {
    /// The service a scenario opened first, kept listening.
    first: Option<TestDevice>,
    /// The service a scenario opened second, on other state.
    second: Option<TestDevice>,
    /// Which device the first service was before it was opened again.
    before: Option<DeviceId>,
}

impl EndpointWorld {
    /// The service a step means by "it": the most recent one opened.
    fn it(&self) -> &Service {
        match (&self.second, &self.first) {
            (Some(second), _) => &second.service,
            (None, Some(first)) => &first.service,
            _ => panic!("no service was opened"),
        }
    }

    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("no service was opened first")
    }
}

#[given("a service was opened somewhere new")]
#[when("a service is opened somewhere new")]
async fn opened_somewhere_new(world: &mut EndpointWorld) {
    world.first = Some(TestDevice::new().await);
}

#[when("a service is opened on the same state again")]
async fn opened_on_the_same_state(world: &mut EndpointWorld) {
    // The first service stops listening before the second starts: two
    // endpoints on one key is a different question, and not this one.
    let first = world.first.take().expect("no service was opened first");
    world.before = Some(first.id());
    world.first = Some(first.restart().await);
}

#[when("a service is opened somewhere else")]
async fn opened_somewhere_else(world: &mut EndpointWorld) {
    world.second = Some(TestDevice::new().await);
}

#[then("it is listening")]
fn it_is_listening(world: &mut EndpointWorld) {
    assert!(
        !world.it().addresses().is_empty(),
        "it is listening nowhere"
    );
}

#[then("it is listening as the device it says it is")]
fn listening_as_itself(world: &mut EndpointWorld) {
    let service = world.it();
    assert_eq!(
        service.listening_as(),
        service.device_id(),
        "it is listening as some other device"
    );
}

#[then("it says at least one address it can be reached at")]
fn says_an_address(world: &mut EndpointWorld) {
    let addresses = world.it().addresses();
    assert!(
        addresses
            .iter()
            .any(|address: &SocketAddr| address.port() != 0),
        "it gave no address worth dialling: {addresses:?}"
    );
}

#[then("it is the same device as before")]
fn same_device_as_before(world: &mut EndpointWorld) {
    let before = world.before.expect("it was not opened again");
    assert_eq!(
        world.first().service.listening_as(),
        before,
        "it opened as a different device"
    );
}

#[then("the two are listening at different addresses")]
fn different_addresses(world: &mut EndpointWorld) {
    let first = world.first().service.addresses();
    let second = world
        .second
        .as_ref()
        .expect("no second service was opened")
        .service
        .addresses();
    assert!(
        !first.iter().any(|address| second.contains(address)),
        "both are listening at {first:?} and {second:?}"
    );
}

#[when("nobody has said whether to relay")]
fn nobody_has_said(_world: &mut EndpointWorld) {}

#[then("this device relays")]
fn this_device_relays(_world: &mut EndpointWorld) {
    assert_eq!(
        Relays::default(),
        Relays::Hosted,
        "a device that nobody has asked reaches only its own network"
    );
}

#[tokio::main]
async fn main() {
    EndpointWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/endpoint.feature", |_, _, scenario| is_built(scenario))
        .await;
}
