//! Keys as Flutter names them, by Linux's evdev code, so the shell's key
//! events carry the ids its `HardwareKeyboard` expects. The table is made at
//! build time from the key data in the Flutter SDK the flake pins
//! (`dev/tools/gen_keycodes/data`), so it follows Flutter as it changes.

/// A key: its evdev code, Flutter's physical id (the USB HID usage), its
/// name (`KeyA`, `ArrowLeft`, `MetaLeft`), and Flutter's logical id where
/// it is not a character's.
pub struct Key {
    pub evdev: u32,
    pub physical: u64,
    pub name: &'static str,
    logical: u64,
    /// The character it types on a US layout, unshifted.
    base: Option<char>,
}

impl Key {
    /// Flutter's logical id: a character's code point (lower case, as a
    /// shortcut names it), or the key's own id.
    pub fn logical(&self) -> u64 {
        match self.base {
            Some(c) => c as u64,
            None if self.logical != 0 => self.logical,
            // Keys with no logical id here: the evdev code, in the plane
            // Flutter keeps for keys GTK names.
            None => 0x0015_0000_0000 | self.evdev as u64,
        }
    }

    pub fn base(&self) -> Option<char> {
        self.base
    }

    pub fn by_evdev(evdev: u32) -> Option<&'static Key> {
        KEYS.binary_search_by_key(&evdev, |k| k.evdev)
            .ok()
            .map(|i| &KEYS[i])
    }

    pub fn by_name(name: &str) -> Option<&'static Key> {
        KEYS.iter().find(|k| k.name == name)
    }

    /// Whether it is a modifier, which the shell hears whoever has the
    /// keyboard, so it always knows what is held.
    pub fn is_modifier(&self) -> bool {
        matches!(
            self.name,
            "ShiftLeft"
                | "ShiftRight"
                | "ControlLeft"
                | "ControlRight"
                | "AltLeft"
                | "AltRight"
                | "MetaLeft"
                | "MetaRight"
        )
    }
}

// Made by build.rs from the Flutter SDK's own key data.
include!(concat!(env!("OUT_DIR"), "/keys.g.rs"));

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keys_are_found_by_code_and_name() {
        let a = Key::by_evdev(30).unwrap();
        assert_eq!(
            (a.name, a.physical, a.logical()),
            ("KeyA", 0x70004, 'a' as u64)
        );
        let tab = Key::by_name("Tab").unwrap();
        assert_eq!((tab.evdev, tab.logical()), (15, 0x100000009));
        assert!(Key::by_name("MetaLeft").unwrap().is_modifier());
        assert!(KEYS.windows(2).all(|w| w[0].evdev < w[1].evdev));
    }

    #[test]
    fn keys_that_type_nothing_carry_flutters_logical_id() {
        assert_eq!(Key::by_name("Numpad7").unwrap().logical(), 0x200000237);
        assert_eq!(
            Key::by_name("AudioVolumeUp").unwrap().logical(),
            0x100000a10
        );
        // The US apostrophe key types its own character, not Flutter's `Quote`.
        assert_eq!(Key::by_name("Quote").unwrap().base(), Some('\''));
    }
}
