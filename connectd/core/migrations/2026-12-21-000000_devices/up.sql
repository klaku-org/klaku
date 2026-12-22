-- The devices this one has paired with.
--
-- `id` is the device's public key: thirty-two bytes, and its name to every
-- other device. `name` is what that device calls itself, kept so a person
-- sees "laptop" rather than a key, and refreshed whenever it pairs again.
-- `address` is where it was last known to be, as postcard: enough to dial
-- it again when nothing can look it up by its id.
CREATE TABLE devices (
    id BLOB NOT NULL PRIMARY KEY,
    name TEXT NOT NULL,
    address BLOB NOT NULL
) STRICT;

-- What this device remembers about itself. One row per setting, so a new
-- setting is a row rather than a migration.
CREATE TABLE settings (
    key TEXT NOT NULL PRIMARY KEY,
    value TEXT NOT NULL
) STRICT;
