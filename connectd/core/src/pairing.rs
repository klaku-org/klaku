//! Two devices agreeing to trust each other.
//!
//! One device makes an invitation, a ticket carried to the other by hand,
//! and the other dials it. The ticket holds the inviting device's address
//! and a secret that device made for this invitation alone. A pairing is
//! answered only while an invitation is open, and only by the device that
//! holds its secret, which is forgotten once used or expired. A device's id
//! is not enough to pair with it, though anyone may learn the id.

use std::collections::HashMap;
use std::sync::Mutex;
use std::time::{Duration, Instant};

use data_encoding::BASE32_NOPAD;
use iroh::endpoint::{Connection, ConnectionError, RecvStream, SendStream, VarInt};
use iroh::{Endpoint, EndpointAddr};
use serde::de::DeserializeOwned;
use serde::{Deserialize, Serialize};

use crate::{DeviceId, Error, Result, Ticket};

/// What this connection is for, and which version of it.
///
/// Iroh hands a connection to whoever claims this name, so it is how a
/// pairing reaches the code that handles pairings.
pub const ALPN: &[u8] = b"klaku/pair/1";

/// Said when a pairing finished, as opposed to a connection that dropped.
const DONE: VarInt = VarInt::from_u32(0);

/// Said when no open invitation matches the secret sent, or none is open.
const REFUSED: VarInt = VarInt::from_u32(1);

/// How long anything a device says while pairing is allowed to be.
const LONGEST: usize = 4096;

/// How long an invitation can be used for, unless its maker says
/// otherwise.
pub const LIFETIME: Duration = Duration::from_secs(10 * 60);

/// The secret an invitation is redeemed with.
type Secret = [u8; 16];

/// What a ticket carries.
#[derive(Serialize, Deserialize)]
struct Invitation {
    address: EndpointAddr,
    secret: Secret,
}

/// What a device says about itself when pairing.
///
/// The address travels so each device can dial the other again without
/// looking it up. The identity does not travel: it is the connection's,
/// and the one thing a device cannot choose for itself.
#[derive(Debug, Serialize, Deserialize)]
pub struct Introduction {
    pub name: String,
    pub address: EndpointAddr,
}

/// What the dialling device sends first: the invitation's secret, then
/// itself.
#[derive(Serialize, Deserialize)]
struct Hello {
    secret: Secret,
    introduction: Introduction,
}

/// A device met by pairing.
pub struct Met {
    pub id: DeviceId,
    pub name: String,
    pub address: EndpointAddr,
}

/// The invitations this device has made and nobody has used yet.
///
/// Held in memory only: a restart ends every invitation, which only costs
/// making another.
#[derive(Default)]
pub struct Invitations {
    open: Mutex<HashMap<Secret, Instant>>,
}

impl Invitations {
    /// Opens an invitation good for `lifetime`, returning its secret.
    pub fn open(&self, lifetime: Duration) -> Secret {
        let secret: Secret = rand::random();
        let mut open = self.lock();
        open.insert(secret, Instant::now() + lifetime);
        secret
    }

    /// Whether any invitation can still be used.
    pub fn any_open(&self) -> bool {
        !self.lock().is_empty()
    }

    /// Uses the invitation `secret` opened, answering whether there was
    /// one. Either way it cannot be used again.
    pub fn redeem(&self, secret: &Secret) -> bool {
        self.lock().remove(secret).is_some()
    }

    /// The open invitations, with those past their time already gone.
    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<Secret, Instant>> {
        let mut open = self.open.lock().expect("the invitations are not poisoned");
        let now = Instant::now();
        open.retain(|_, until| *until > now);
        open
    }
}

/// Turns this device's address and an invitation's secret into something
/// a person can carry to another device.
///
/// Postcard in upper-case base32 without padding: it survives being read
/// aloud or pasted into a chat, and fits a QR code's alphanumeric mode.
pub fn ticket(address: EndpointAddr, secret: Secret) -> Result<Ticket> {
    let packed =
        postcard::to_stdvec(&Invitation { address, secret }).map_err(|_| Error::InvalidTicket)?;
    Ok(Ticket(BASE32_NOPAD.encode(&packed)))
}

/// Reads back what [`ticket`] wrote.
fn invitation(ticket: &Ticket) -> Result<Invitation> {
    let packed = BASE32_NOPAD
        .decode(ticket.0.trim().to_ascii_uppercase().as_bytes())
        .map_err(|_| Error::InvalidTicket)?;
    postcard::from_bytes(&packed).map_err(|_| Error::InvalidTicket)
}

/// Pairs with the device `ticket` came from, saying `about` this one and
/// learning what that one says about itself, and returns it once it has
/// been passed to `remember`.
///
/// The device is remembered before this one says it is done, which is
/// what the other device waits for before it starts keeping in touch: by
/// then it is already known here, so its first connection is not refused
/// as a stranger's, which would read as this device having forgotten it.
pub async fn dial(
    endpoint: &Endpoint,
    ticket: &Ticket,
    about: Introduction,
    remember: impl FnOnce(&Met) -> Result<()>,
) -> Result<Met> {
    let Invitation { address, secret } = invitation(ticket)?;
    let wanted = DeviceId::from(address.id);
    let connection = endpoint
        .connect(address, ALPN)
        .await
        .map_err(|_| Error::Unreachable(wanted))?;
    let exchanged = async {
        let (mut sending, mut receiving) = connection.open_bi().await.map_err(failed)?;
        send(
            &mut sending,
            &Hello {
                secret,
                introduction: about,
            },
        )
        .await?;
        receive::<Introduction>(&mut receiving).await
    };
    let theirs = match exchanged.await {
        Ok(theirs) => theirs,
        Err(error) => return Err(refused(&connection).unwrap_or(error)),
    };
    let met = Met {
        id: connection.remote_id().into(),
        name: theirs.name,
        address: theirs.address,
    };
    remember(&met)?;
    // The dialling side says when it is done. The other is waiting on
    // exactly this, and closing before it has read would lose what it was
    // just sent.
    connection.close(DONE, b"paired");
    Ok(met)
}

/// Answers a device pairing with this one, saying `about` this one, if it
/// holds the secret of an invitation still open, and returns it once it has
/// been passed to `remember`.
///
/// The device is remembered before this one answers, so by the time the
/// other device has finished pairing, it is already known here: anything it
/// sends straight after is not taken for a stranger's. It returns once the
/// other device has said it is done, by which time that device has written
/// this one down too.
///
/// Refuses before reading anything when no invitation is open, so a device
/// that is not being paired with does no work for a stranger.
pub async fn serve(
    connection: Connection,
    invitations: &Invitations,
    about: impl FnOnce() -> Result<Introduction>,
    remember: impl FnOnce(&Met) -> Result<()>,
) -> Result<Option<Met>> {
    if !invitations.any_open() {
        connection.close(REFUSED, b"no invitation is open");
        return Ok(None);
    }
    let (mut sending, mut receiving) = connection.accept_bi().await.map_err(failed)?;
    let hello: Hello = receive(&mut receiving).await?;
    if !invitations.redeem(&hello.secret) {
        connection.close(REFUSED, b"no such invitation");
        return Ok(None);
    }
    let met = Met {
        id: connection.remote_id().into(),
        name: hello.introduction.name,
        address: hello.introduction.address,
    };
    remember(&met)?;
    send(&mut sending, &about()?).await?;
    // Held open until the other device closes it, so what was just sent
    // is still there to be read.
    connection.closed().await;
    Ok(Some(met))
}

/// [`Error::Refused`], if that is why `connection` closed.
fn refused(connection: &Connection) -> Option<Error> {
    match connection.close_reason()? {
        ConnectionError::ApplicationClosed(close) if close.error_code == REFUSED => {
            Some(Error::Refused)
        }
        _ => None,
    }
}

async fn send<T: Serialize>(stream: &mut SendStream, saying: &T) -> Result<()> {
    let said = postcard::to_stdvec(saying).map_err(failed)?;
    stream.write_all(&said).await.map_err(failed)?;
    stream.finish().map_err(failed)?;
    Ok(())
}

async fn receive<T: DeserializeOwned>(stream: &mut RecvStream) -> Result<T> {
    let said = stream.read_to_end(LONGEST).await.map_err(failed)?;
    postcard::from_bytes(&said).map_err(failed)
}

fn failed(error: impl std::fmt::Display) -> Error {
    Error::PairingFailed(error.to_string())
}
