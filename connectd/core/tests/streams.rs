//! Step definitions for `tests/streams.feature`.

mod harness;

use cucumber::{World, given, then, when};
use harness::{PATIENCE, TestDevice, is_built};
use klaku_connectd::{DeviceId, Error, Link, Protocol};
use tokio::sync::oneshot;

#[derive(Debug, Default, World)]
struct StreamsWorld {
    first: Option<TestDevice>,
    second: Option<TestDevice>,
    /// What the first device's listening app heard, and from whom.
    heard: Option<oneshot::Receiver<(DeviceId, Vec<u8>)>>,
    /// The stream the second device's app opened.
    link: Option<Link>,
    /// Why opening a stream failed.
    failure: Option<Error>,
}

impl StreamsWorld {
    fn first(&self) -> &TestDevice {
        self.first.as_ref().expect("there is no first device")
    }

    fn second(&self) -> &TestDevice {
        self.second.as_ref().expect("there is no second device")
    }
}

fn protocol(app: &str, name: &str) -> Protocol {
    Protocol {
        app: app.to_owned(),
        name: name.to_owned(),
    }
}

#[given("two paired devices")]
async fn two_paired_devices(world: &mut StreamsWorld) {
    let first = TestDevice::new().await;
    let second = TestDevice::new().await;
    second.pair_with(&first).await;
    world.first = Some(first);
    world.second = Some(second);
}

#[given("two devices that have not paired")]
async fn two_unpaired_devices(world: &mut StreamsWorld) {
    world.first = Some(TestDevice::new().await);
    world.second = Some(TestDevice::new().await);
}

#[given(expr = "the first's {string} app is listening for {string}")]
async fn first_listens(world: &mut StreamsWorld, app: String, name: String) {
    let mut links = world.first().service.listen(protocol(&app, &name));
    let (heard, hearing) = oneshot::channel();
    world.heard = Some(hearing);
    // An echo: whatever arrives is written back, then the stream ends.
    tokio::spawn(async move {
        let Some(mut link) = links.recv().await else {
            return;
        };
        let said = link.receiving.read_to_end(1024).await.expect("it can read");
        link.sending.write_all(&said).await.expect("it can write");
        link.sending.finish().expect("it can finish");
        heard.send((link.device, said)).ok();
        link.connection.closed().await;
    });
}

#[when(expr = "the second's {string} app opens a stream to {string} on the first and says {string}")]
async fn second_opens_and_says(world: &mut StreamsWorld, app: String, name: String, said: String) {
    let first = world.first().id();
    let mut link = world
        .second()
        .service
        .open_stream(first, &protocol(&app, &name))
        .await
        .expect("the stream opens");
    link.sending.write_all(said.as_bytes()).await.expect("it can write");
    link.sending.finish().expect("it can finish");
    world.link = Some(link);
}

#[when(expr = "the second's {string} app opens a stream to {string} on the first")]
async fn second_opens(world: &mut StreamsWorld, app: String, name: String) {
    let first = world.first().id();
    match world.second().service.open_stream(first, &protocol(&app, &name)).await {
        Ok(link) => world.link = Some(link),
        Err(error) => world.failure = Some(error),
    }
}

#[then(expr = "the first's app hears {string} from the second")]
async fn first_hears(world: &mut StreamsWorld, said: String) {
    let hearing = world.heard.take().expect("nobody was listening");
    let (from, heard) = tokio::time::timeout(PATIENCE, hearing)
        .await
        .expect("it heard something in time")
        .expect("the listener heard something");
    assert_eq!(from, world.second().id(), "it heard from someone else");
    assert_eq!(String::from_utf8_lossy(&heard), said);
}

#[then(expr = "the second's app hears back {string}")]
async fn second_hears_back(world: &mut StreamsWorld, said: String) {
    let link = world.link.as_mut().expect("no stream was opened");
    let back = tokio::time::timeout(PATIENCE, link.receiving.read_to_end(1024))
        .await
        .expect("it heard back in time")
        .expect("it can read");
    assert_eq!(String::from_utf8_lossy(&back), said);
}

#[then("the stream is closed without an answer")]
async fn closed_without_answer(world: &mut StreamsWorld) {
    let link = world.link.as_mut().expect("no stream was opened");
    let read = tokio::time::timeout(PATIENCE, link.receiving.read_to_end(1024))
        .await
        .expect("the stream ended in time");
    assert!(read.is_err(), "it was answered: {read:?}");
}

#[then("it reports it has not paired with that device")]
fn reports_unknown(world: &mut StreamsWorld) {
    match &world.failure {
        Some(Error::UnknownDevice(_)) => {}
        other => panic!("opening answered {other:?}"),
    }
}

#[tokio::main]
async fn main() {
    StreamsWorld::cucumber()
        .fail_on_skipped()
        .filter_run_and_exit("tests/streams.feature", |_, _, scenario| is_built(scenario))
        .await;
}
