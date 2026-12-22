//! What every feature's runner shares: a device on throwaway state, and
//! waiting for what its streams say.

// Every runner compiles the whole module but uses only the part its feature
// needs.
#![allow(dead_code)]

use std::sync::Arc;
use std::time::Duration;

use cucumber::gherkin;
use futures::StreamExt;
use klaku_connectd::{Device, DeviceId, Relays, Service};
use tempfile::TempDir;

/// How long a test waits for something to happen before deciding it will
/// not.
///
/// Long enough for a device that has just been closed and opened again to
/// be dialled after its first failed try, and short enough that a hung
/// stream fails the suite instead of stalling it.
pub const PATIENCE: Duration = Duration::from_secs(30);

/// A device: a service, shared so a socket can serve it too, and the state
/// it keeps between openings.
pub struct TestDevice {
    pub service: Arc<Service>,
    pub state: TempDir,
}

impl TestDevice {
    /// Opens a service on `state`, without relays: a test runs several on
    /// one machine and should reach nobody else.
    pub async fn open(state: TempDir) -> TestDevice {
        let service = Service::open_with(state.path().to_path_buf(), Relays::None)
            .await
            .expect("the service opens");
        TestDevice {
            service: Arc::new(service),
            state,
        }
    }

    /// Opens a service on state that is thrown away with the test.
    pub async fn new() -> TestDevice {
        TestDevice::open(TempDir::new().expect("a state folder")).await
    }

    /// Opens a service called `name`.
    pub async fn called(name: &str) -> TestDevice {
        let device = TestDevice::new().await;
        device.service.set_device_name(name).expect("a name is set");
        device
    }

    pub fn id(&self) -> DeviceId {
        self.service.device_id()
    }

    /// Closes and opens again on the same state, as a restart would.
    pub async fn restart(self) -> TestDevice {
        self.service.close().await;
        TestDevice::open(self.state).await
    }

    /// Pairs with `other`, failing the test if that fails.
    pub async fn pair_with(&self, other: &TestDevice) {
        let ticket = other.service.invite().await.expect("an invitation");
        self.service.pair(ticket).await.expect("pairing works");
    }

    /// The devices it knows, at the first emission where `enough` says so.
    ///
    /// Pairing writes on both devices, and the one that was dialled writes
    /// after answering, so the other side may ask before it has finished.
    pub async fn devices_once(&self, enough: impl Fn(&[Device]) -> bool) -> Vec<Device> {
        let mut known = self.service.devices();
        let waiting = async {
            loop {
                let listed = known
                    .next()
                    .await
                    .expect("the devices stream ended")
                    .expect("the devices can be read");
                if enough(&listed) {
                    return listed;
                }
            }
        };
        match tokio::time::timeout(PATIENCE, waiting).await {
            Ok(listed) => listed,
            Err(_) => panic!("the devices never got to what was wanted in {PATIENCE:?}"),
        }
    }

    /// Waits until it lists `other` as online, or offline.
    pub async fn sees(&self, other: DeviceId, online: bool) {
        self.devices_once(|listed| {
            listed
                .iter()
                .any(|device| device.id == other && device.online == online)
        })
        .await;
    }
}

impl std::fmt::Debug for TestDevice {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("TestDevice").field("id", &self.id()).finish()
    }
}

/// Whether `scenario` is meant to pass yet: one tagged `@todo` records a
/// case still to build, and is skipped rather than failed.
pub fn is_built(scenario: &gherkin::Scenario) -> bool {
    !scenario.tags.iter().any(|tag| tag == "todo")
}
