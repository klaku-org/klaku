use std::path::{Path, PathBuf};

use iroh::SecretKey;

use crate::{Error, Result};

/// What the key is called inside the service's state folder.
const KEY: &str = "device.key";

/// The key's permissions: readable and writable by its owner, and by
/// nobody else.
///
/// Anyone who can read this file can be this device.
#[cfg(unix)]
const OWNER_ONLY: u32 = 0o600;

/// Reads this device's key, making one the first time.
///
/// A key that is there but cannot be read is an error rather than a reason
/// to make another. Making another would let the service open, and leave
/// every device paired with this one trusting a device that no longer
/// exists — at the moment nothing is yet wrong enough for anyone to
/// notice.
pub fn open(state: &Path) -> Result<SecretKey> {
    let path = state.join(KEY);
    match std::fs::read(&path) {
        Ok(bytes) => read(&path, &bytes),
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => create(&path),
        Err(error) => Err(Error::Io(error)),
    }
}

fn read(path: &Path, bytes: &[u8]) -> Result<SecretKey> {
    let bytes: [u8; 32] = bytes
        .try_into()
        .map_err(|_| Error::InvalidKey(path.to_path_buf()))?;
    Ok(SecretKey::from_bytes(&bytes))
}

fn create(path: &Path) -> Result<SecretKey> {
    let key = SecretKey::generate();
    write(path, &key.to_bytes())?;
    Ok(key)
}

/// Writes the key, never readable by anyone but its owner.
///
/// The permissions go on as the file is made rather than after it, so
/// there is no moment at which the key is on disk and readable.
#[cfg(unix)]
fn write(path: &Path, bytes: &[u8; 32]) -> Result<()> {
    use std::io::Write;
    use std::os::unix::fs::OpenOptionsExt;

    let mut file = std::fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(OWNER_ONLY)
        .open(path)?;
    file.write_all(bytes)?;
    Ok(())
}

#[cfg(not(unix))]
fn write(path: &Path, bytes: &[u8; 32]) -> Result<()> {
    std::fs::write(path, bytes)?;
    Ok(())
}

/// Where the key is kept, for whoever has to back it up or check it.
pub fn key_path(state: &Path) -> PathBuf {
    state.join(KEY)
}
