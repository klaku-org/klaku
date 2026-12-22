//! Step definitions for `tests/pairing.feature`.

mod harness;

use std::time::Duration;

use cucumber::{World, given, then, when};
use harness::{TestDevice, is_built};
use klaku_connectd::{Error, Ticket};

#[derive(Debug, Default, World)]
struct PairingWorld {
    first: Option<TestDevice>,
    second: Option<TestDevice>,
    third: Option<TestDevice>,
    /// The invitation a scenario is pairing with.
    invitation: Option<Ticket>,
    /// What pairing answered.
    tried: Option<Result<(), Error>>,
}

impl PairingWorld {
    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &TestDevice {
        self.second.as_ref().expect("there is no second device")
    }

    fn third(&self) -> &TestDevice {
        self.third.as_ref().expect("there is no third device")
    }

    fn invitation(&self) -> Ticket {
        self.invitation.clone().expect("there is no invitation")
    }

    async fn second_pairs_with_first(&mut self) {
        let invitation = self.first().service.invite().await.expect("an invitation");
        let tried = self.second().service.pair(invitation.clone()).await;
        if let Err(error) = &tried {
            panic!("pairing failed: {error}");
        }
        self.invitation = Some(invitation);
    }
}

#[given("a device")]
async fn a_device(world: &mut PairingWorld) {
    world.first = Some(TestDevice::new().await);
}

#[given("another device")]
async fn another_device(world: &mut PairingWorld) {
    world.second = Some(TestDevice::new().await);
}

#[given("a third device")]
async fn a_third_device(world: &mut PairingWorld) {
    world.third = Some(TestDevice::new().await);
}

#[given(expr = "a device called {string}")]
async fn a_device_called(world: &mut PairingWorld, name: String) {
    world.first = Some(TestDevice::called(&name).await);
}

#[given(expr = "another device called {string}")]
async fn another_device_called(world: &mut PairingWorld, name: String) {
    world.second = Some(TestDevice::called(&name).await);
}

#[given("an invitation from a device that has gone")]
async fn invitation_from_a_gone_device(world: &mut PairingWorld) {
    let gone = TestDevice::new().await;
    world.invitation = Some(gone.service.invite().await.expect("an invitation"));
    gone.service.close().await;
}

#[given("the first has made another invitation")]
async fn first_makes_another(world: &mut PairingWorld) {
    world.first().service.invite().await.expect("an invitation");
}

#[given("the first made an invitation good for one second")]
async fn first_makes_a_short_one(world: &mut PairingWorld) {
    let invitation = world
        .first()
        .service
        .invite_for(Duration::from_secs(1))
        .await
        .expect("an invitation");
    world.invitation = Some(invitation);
}

#[when("it makes an invitation")]
async fn it_makes_an_invitation(world: &mut PairingWorld) {
    world.invitation = Some(world.first().service.invite().await.expect("an invitation"));
}

#[given("the second has paired with the first's invitation")]
#[when("the second pairs with the first's invitation")]
#[when("the second pairs with a new invitation from the first")]
async fn second_pairs_with_first(world: &mut PairingWorld) {
    world.second_pairs_with_first().await;
}

#[when("the second pairs with it two seconds later")]
async fn second_pairs_later(world: &mut PairingWorld) {
    tokio::time::sleep(Duration::from_secs(2)).await;
    world.tried = Some(world.second().service.pair(world.invitation()).await);
}

#[when("the third pairs with that same invitation")]
#[when("the third pairs with the invitation the second used")]
async fn third_pairs_with_used(world: &mut PairingWorld) {
    world.tried = Some(world.third().service.pair(world.invitation()).await);
}

#[when("it pairs with that invitation")]
async fn pairs_with_that_invitation(world: &mut PairingWorld) {
    world.tried = Some(world.first().service.pair(world.invitation()).await);
}

#[when(expr = "it pairs with {string}")]
async fn it_pairs_with(world: &mut PairingWorld, text: String) {
    world.tried = Some(world.first().service.pair(Ticket(text)).await);
}

#[when("both devices are closed and opened again")]
async fn both_are_restarted(world: &mut PairingWorld) {
    let first = world.first.take().expect("there is no first device");
    let second = world.second.take().expect("there is no second device");
    world.first = Some(first.restart().await);
    world.second = Some(second.restart().await);
}

#[then("the invitation says how to reach it")]
fn invitation_says_how(world: &mut PairingWorld) {
    let Ticket(text) = world.invitation();
    assert!(!text.is_empty(), "the invitation says nothing");
}

#[then("the first lists the second as a device it knows")]
async fn first_knows_second(world: &mut PairingWorld) {
    let wanted = world.second().id();
    world
        .first()
        .devices_once(|known| known.iter().any(|device| device.id == wanted))
        .await;
}

#[then("the second lists the first as a device it knows")]
async fn second_knows_first(world: &mut PairingWorld) {
    let wanted = world.first().id();
    world
        .second()
        .devices_once(|known| known.iter().any(|device| device.id == wanted))
        .await;
}

#[then(expr = "the second lists a device called {string}")]
async fn second_lists_a_device_called(world: &mut PairingWorld, name: String) {
    world
        .second()
        .devices_once(|known| known.iter().any(|device| device.name == name))
        .await;
}

#[then(expr = "the first lists a device called {string}")]
async fn first_lists_a_device_called(world: &mut PairingWorld, name: String) {
    world
        .first()
        .devices_once(|known| known.iter().any(|device| device.name == name))
        .await;
}

#[then("the second lists the first once")]
async fn second_lists_first_once(world: &mut PairingWorld) {
    let wanted = world.first().id();
    let known = world.second().devices_once(|known| !known.is_empty()).await;
    let times = known.iter().filter(|device| device.id == wanted).count();
    assert_eq!(times, 1, "the second knows {known:?}");
}

#[then("the first does not list the third")]
async fn first_does_not_list_third(world: &mut PairingWorld) {
    let unwanted = world.third().id();
    let known = world.first().devices_once(|_| true).await;
    assert!(
        !known.iter().any(|device| device.id == unwanted),
        "the first knows the third: {known:?}"
    );
}

#[then("it reports the device cannot be reached")]
fn reports_unreachable(world: &mut PairingWorld) {
    match &world.tried {
        Some(Err(Error::Unreachable(_))) => {}
        other => panic!("pairing answered {other:?}"),
    }
}

#[then("it reports that is not an invitation")]
fn reports_not_an_invitation(world: &mut PairingWorld) {
    match &world.tried {
        Some(Err(Error::InvalidTicket)) => {}
        other => panic!("pairing answered {other:?}"),
    }
}

#[then("it reports the pairing was refused")]
fn reports_refused(world: &mut PairingWorld) {
    match &world.tried {
        Some(Err(Error::Refused)) => {}
        other => panic!("pairing answered {other:?}"),
    }
}

#[then("it knows no devices")]
async fn knows_no_devices(world: &mut PairingWorld) {
    let known = world.first().devices_once(|_| true).await;
    assert!(known.is_empty(), "it knows {known:?}");
}

#[then("the second knows no devices")]
async fn second_knows_no_devices(world: &mut PairingWorld) {
    let known = world.second().devices_once(|_| true).await;
    assert!(known.is_empty(), "it knows {known:?}");
}

#[then("the third knows no devices")]
async fn third_knows_no_devices(world: &mut PairingWorld) {
    let known = world.third().devices_once(|_| true).await;
    assert!(known.is_empty(), "it knows {known:?}");
}

#[tokio::main]
async fn main() {
    PairingWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/pairing.feature", |_, _, scenario| is_built(scenario))
        .await;
}
