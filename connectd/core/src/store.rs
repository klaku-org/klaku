use std::path::Path;

use diesel::prelude::*;
use diesel::sqlite::SqliteConnection;
use diesel_migrations::{EmbeddedMigrations, MigrationHarness, embed_migrations};

use crate::{Device, DeviceId, Error, Result};

/// The migrations, built into the binary so there is nothing to ship
/// beside it.
const MIGRATIONS: EmbeddedMigrations = embed_migrations!();

/// What this device remembers between runs: the devices it has paired
/// with, and what it calls itself.
pub struct Store {
    connection: SqliteConnection,
}

mod schema {
    diesel::table! {
        devices (id) {
            id -> Binary,
            name -> Text,
            address -> Binary,
        }
    }

    diesel::table! {
        settings (key) {
            key -> Text,
            value -> Text,
        }
    }
}

#[derive(Queryable, Insertable)]
#[diesel(table_name = schema::devices)]
struct Row {
    id: Vec<u8>,
    name: String,
    address: Vec<u8>,
}

#[derive(Queryable, Insertable)]
#[diesel(table_name = schema::settings)]
struct Setting {
    key: String,
    value: String,
}

/// The setting holding what this device calls itself.
const DEVICE_NAME: &str = "device_name";

impl Store {
    /// Opens the store in `state`, making it and bringing it up to date.
    pub fn open(state: &Path) -> Result<Store> {
        let path = state.join("connect.db");
        let mut connection =
            SqliteConnection::establish(&path.to_string_lossy()).map_err(unreadable)?;
        connection
            .run_pending_migrations(MIGRATIONS)
            .map_err(unreadable)?;
        Ok(Store { connection })
    }

    /// Every device this one has paired with, none of them online: whether
    /// one is online is the service's to say, not the store's.
    pub fn devices(&mut self) -> Result<Vec<Device>> {
        use schema::devices::dsl::devices;

        let rows: Vec<Row> = devices.load(&mut self.connection).map_err(unreadable)?;
        Ok(rows.into_iter().filter_map(Row::into_device).collect())
    }

    /// Whether this device has paired with `device`.
    pub fn knows(&mut self, device: DeviceId) -> Result<bool> {
        Ok(self.address_of(device)?.is_some())
    }

    /// Remembers `device` and where it was, or updates both if it is
    /// already known.
    ///
    /// Pairing with a device already paired with is not an error: a person
    /// who pairs twice meant to, and the second pairing carries a name and
    /// an address that may both have changed since the first.
    pub fn remember(&mut self, device: DeviceId, name: &str, address: &[u8]) -> Result<()> {
        use schema::devices::dsl::{address as at, devices, name as called};

        diesel::insert_into(devices)
            .values(Row {
                id: device.0.to_vec(),
                name: name.to_owned(),
                address: address.to_vec(),
            })
            .on_conflict(schema::devices::id)
            .do_update()
            .set((called.eq(name), at.eq(address)))
            .execute(&mut self.connection)
            .map_err(unreadable)?;
        Ok(())
    }

    /// Forgets `device`, returning it as it was known, or nothing if this
    /// device had not paired with it.
    ///
    /// Nothing about it is kept: a device forgotten is a stranger again,
    /// and pairing with it afresh is as for any other.
    pub fn forget(&mut self, device: DeviceId) -> Result<Option<Device>> {
        use schema::devices::dsl::{devices, id};

        let row: Option<Row> = devices
            .filter(id.eq(device.0.to_vec()))
            .first(&mut self.connection)
            .optional()
            .map_err(unreadable)?;
        diesel::delete(devices.filter(id.eq(device.0.to_vec())))
            .execute(&mut self.connection)
            .map_err(unreadable)?;
        Ok(row.and_then(Row::into_device))
    }

    /// Where `device` was last known to be, or nothing if this device has
    /// not paired with it.
    pub fn address_of(&mut self, device: DeviceId) -> Result<Option<Vec<u8>>> {
        use schema::devices::dsl::{address, devices, id};

        devices
            .filter(id.eq(device.0.to_vec()))
            .select(address)
            .first(&mut self.connection)
            .optional()
            .map_err(unreadable)
    }

    /// What this device calls itself, which is what every device it pairs
    /// with will show.
    ///
    /// The machine's own name until someone says otherwise: a person who
    /// has not chosen still recognises their laptop by what the laptop is
    /// already called.
    pub fn device_name(&mut self) -> Result<String> {
        match self.setting(DEVICE_NAME)? {
            Some(chosen) => Ok(chosen),
            None => Ok(sysinfo::System::host_name().unwrap_or_else(|| "Klaku".to_owned())),
        }
    }

    /// Whether someone has chosen what this device calls itself.
    pub fn has_chosen_name(&mut self) -> Result<bool> {
        Ok(self.setting(DEVICE_NAME)?.is_some())
    }

    /// Chooses what this device calls itself.
    pub fn set_device_name(&mut self, name: &str) -> Result<()> {
        use schema::settings::dsl::{settings, value};

        diesel::insert_into(settings)
            .values(Setting {
                key: DEVICE_NAME.to_owned(),
                value: name.to_owned(),
            })
            .on_conflict(schema::settings::key)
            .do_update()
            .set(value.eq(name))
            .execute(&mut self.connection)
            .map_err(unreadable)?;
        Ok(())
    }

    fn setting(&mut self, wanted: &str) -> Result<Option<String>> {
        use schema::settings::dsl::{key, settings, value};

        settings
            .filter(key.eq(wanted))
            .select(value)
            .first(&mut self.connection)
            .optional()
            .map_err(unreadable)
    }
}

impl Row {
    /// The device this row is, or nothing for a row whose id is not
    /// thirty-two bytes, which this code cannot have written.
    fn into_device(self) -> Option<Device> {
        Some(Device {
            id: DeviceId(self.id.try_into().ok()?),
            name: self.name,
            online: false,
        })
    }
}

fn unreadable(error: impl std::fmt::Display) -> Error {
    Error::Unreadable(error.to_string())
}
