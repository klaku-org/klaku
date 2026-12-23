//! Step definitions for `tests/forgetting.feature`.

mod harness;

use cucumber::{World, given, then, when};
use futures::StreamExt;
use futures::stream::BoxStream;
use harness::{PATIENCE, TestDevice, is_built};
use klaku_connectd::{Device, Error};

#[derive(Default, World)]
struct ForgettingWorld {
    first: Option<TestDevice>,
    second: Option<TestDevice>,
    /// The devices that forgot the second, watched from before the
    /// forgetting so nothing said is missed.
    forgotten_by: Option<BoxStream<'static, Device>>,
    outcome: Option<Result<(), Error>>,
}

impl std::fmt::Debug for ForgettingWorld {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("ForgettingWorld")
            .field("first", &self.first)
            .field("second", &self.second)
            .finish()
    }
}

impl ForgettingWorld {
    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &TestDevice {
        self.second.as_ref().expect("there is no second device")
    }
}

#[given("two paired devices")]
async fn two_paired_devices(world: &mut ForgettingWorld) {
    let first = TestDevice::new().await;
    let second = TestDevice::new().await;
    world.forgotten_by = Some(second.service.forgotten());
    second.pair_with(&first).await;
    world.first = Some(first);
    world.second = Some(second);
}

#[given("two devices that have not paired")]
async fn two_unpaired_devices(world: &mut ForgettingWorld) {
    world.first = Some(TestDevice::new().await);
    world.second = Some(TestDevice::new().await);
}

#[given("the second has been closed")]
async fn second_is_closed(world: &mut ForgettingWorld) {
    world.second().service.close().await;
}

#[when("the second is opened again")]
async fn second_is_opened(world: &mut ForgettingWorld) {
    let second = world.second.take().expect("there is no second device");
    world.second = Some(TestDevice::open(second.state).await);
}

#[given("the first has forgotten the second")]
#[when("the first forgets the second")]
async fn first_forgets_second(world: &mut ForgettingWorld) {
    world.outcome = Some(world.first().service.forget(world.second().id()));
}

#[when("the second pairs with a new invitation from the first")]
async fn second_pairs_again(world: &mut ForgettingWorld) {
    world.second().pair_with(world.first()).await;
}

#[then("the first knows no devices")]
async fn first_knows_nobody(world: &mut ForgettingWorld) {
    world.first().devices_once(<[Device]>::is_empty).await;
}

#[given("the second knows no devices")]
#[then("the second knows no devices")]
async fn second_knows_nobody(world: &mut ForgettingWorld) {
    world.second().devices_once(<[Device]>::is_empty).await;
}

#[then("the second hears that the first forgot it")]
async fn second_hears(world: &mut ForgettingWorld) {
    let first = world.first().id();
    let forgotten_by = world.forgotten_by.as_mut().expect("the second is watching");
    let heard = tokio::time::timeout(PATIENCE, forgotten_by.next())
        .await
        .expect("the second heard in time")
        .expect("the stream did not end");
    assert_eq!(heard.id, first);
}

#[then("it reports it has not paired with that device")]
async fn reports_unknown(world: &mut ForgettingWorld) {
    let outcome = world.outcome.take().expect("something was forgotten");
    assert!(
        matches!(outcome, Err(Error::UnknownDevice(_))),
        "expected UnknownDevice, got {outcome:?}"
    );
}

#[given("the first sees the second online")]
#[then("the first sees the second online")]
async fn first_sees_second_online(world: &mut ForgettingWorld) {
    world.first().sees(world.second().id(), true).await;
}

#[then("the second sees the first online")]
async fn second_sees_first_online(world: &mut ForgettingWorld) {
    world.second().sees(world.first().id(), true).await;
}

#[then("each still knows the other")]
async fn each_knows_the_other(world: &mut ForgettingWorld) {
    let (first, second) = (world.first().id(), world.second().id());
    let knows = |devices: Vec<Device>, other| devices.iter().any(|device| device.id == other);
    assert!(knows(world.first().devices_once(|_| true).await, second));
    assert!(knows(world.second().devices_once(|_| true).await, first));
}

#[tokio::main]
async fn main() {
    ForgettingWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/forgetting.feature", |_, _, scenario| is_built(scenario))
        .await;
}
