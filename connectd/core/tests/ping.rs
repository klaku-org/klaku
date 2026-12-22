//! Step definitions for `tests/ping.feature`.

mod harness;

use cucumber::{World, given, then, when};
use harness::{TestDevice, is_built};
use klaku_connectd::{Error, Path, Ping};

#[derive(Debug, Default, World)]
struct PingWorld {
    first: Option<TestDevice>,
    second: Option<TestDevice>,
    /// What the ping answered.
    pinged: Option<Result<Ping, Error>>,
}

impl PingWorld {
    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &TestDevice {
        self.second.as_ref().expect("there is no second device")
    }

    fn ping(&self) -> &Ping {
        match &self.pinged {
            Some(Ok(ping)) => ping,
            other => panic!("the ping answered {other:?}"),
        }
    }
}

#[given("two paired devices")]
async fn two_paired_devices(world: &mut PingWorld) {
    let first = TestDevice::new().await;
    let second = TestDevice::new().await;
    second.pair_with(&first).await;
    world.first = Some(first);
    world.second = Some(second);
}

#[given("two devices that have not paired")]
async fn two_unpaired_devices(world: &mut PingWorld) {
    world.first = Some(TestDevice::new().await);
    world.second = Some(TestDevice::new().await);
}

#[given("the first has been closed")]
async fn first_is_closed(world: &mut PingWorld) {
    world.first().service.close().await;
}

#[when("the second pings the first")]
async fn second_pings_first(world: &mut PingWorld) {
    world.pinged = Some(world.second().service.ping(world.first().id()).await);
}

#[when("the first pings the second")]
async fn first_pings_second(world: &mut PingWorld) {
    world.pinged = Some(world.first().service.ping(world.second().id()).await);
}

#[then("the ping came back")]
fn ping_came_back(world: &mut PingWorld) {
    let ping = world.ping();
    assert!(!ping.round_trip.is_zero(), "it came back in no time: {ping:?}");
}

#[then("it came directly")]
fn came_directly(world: &mut PingWorld) {
    assert_eq!(world.ping().path, Path::Direct);
}

#[then("it reports it has not paired with that device")]
fn reports_unknown(world: &mut PingWorld) {
    match &world.pinged {
        Some(Err(Error::UnknownDevice(_))) => {}
        other => panic!("the ping answered {other:?}"),
    }
}

#[then("it reports the device cannot be reached")]
fn reports_unreachable(world: &mut PingWorld) {
    match &world.pinged {
        Some(Err(Error::Unreachable(_))) => {}
        other => panic!("the ping answered {other:?}"),
    }
}

#[tokio::main]
async fn main() {
    PingWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/ping.feature", |_, _, scenario| is_built(scenario))
        .await;
}
