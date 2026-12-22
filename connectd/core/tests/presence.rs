//! Step definitions for `tests/presence.feature`.

mod harness;

use cucumber::{World, given, then, when};
use harness::{TestDevice, is_built};

#[derive(Debug, Default, World)]
struct PresenceWorld {
    first: Option<TestDevice>,
    second: Option<TestDevice>,
}

impl PresenceWorld {
    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &TestDevice {
        self.second.as_ref().expect("there is no second device")
    }
}

#[given("two paired devices")]
async fn two_paired_devices(world: &mut PresenceWorld) {
    let first = TestDevice::new().await;
    let second = TestDevice::new().await;
    second.pair_with(&first).await;
    world.first = Some(first);
    world.second = Some(second);
}

#[when("the second is closed")]
async fn second_is_closed(world: &mut PresenceWorld) {
    world.second().service.close().await;
}

#[when("the second is closed and opened again")]
async fn second_is_restarted(world: &mut PresenceWorld) {
    let second = world.second.take().expect("there is no second device");
    world.second = Some(second.restart().await);
}

#[when("both devices are closed and opened again")]
async fn both_are_restarted(world: &mut PresenceWorld) {
    let first = world.first.take().expect("there is no first device");
    let second = world.second.take().expect("there is no second device");
    world.first = Some(first.restart().await);
    world.second = Some(second.restart().await);
}

#[given("the first sees the second online")]
#[then("the first sees the second online")]
async fn first_sees_second_online(world: &mut PresenceWorld) {
    world.first().sees(world.second().id(), true).await;
}

#[then("the second sees the first online")]
async fn second_sees_first_online(world: &mut PresenceWorld) {
    world.second().sees(world.first().id(), true).await;
}

#[then("the first sees the second offline")]
async fn first_sees_second_offline(world: &mut PresenceWorld) {
    world.first().sees(world.second().id(), false).await;
}

#[tokio::main]
async fn main() {
    PresenceWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/presence.feature", |_, _, scenario| is_built(scenario))
        .await;
}
