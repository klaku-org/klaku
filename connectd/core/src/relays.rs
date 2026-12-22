use iroh::endpoint::{Builder, Endpoint, presets};

/// How this device reaches devices it cannot reach directly, and how it
/// is found again once its address has changed.
///
/// Two devices behind different home routers usually cannot dial each
/// other, and a relay stands in between. It never sees what it carries,
/// but it does see who is talking to whom and when.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum Relays {
    /// The relays and name servers Iroh's authors run.
    ///
    /// The default, because without them a device is found only at an
    /// address somebody already knows. A paired device is looked up by its
    /// id on the name servers, which also tells them where every Klaku
    /// device is; that is an open decision in `connectd/todo.md`.
    #[default]
    Hosted,
    /// None: only devices this one can reach directly, at an address it
    /// was given.
    ///
    /// For tests, which run several services on one machine and should
    /// reach nobody else.
    None,
}

impl Relays {
    /// An endpoint builder set up the way this choice means.
    ///
    /// `Minimal` rather than Iroh's `N0DisableRelay` for [`Relays::None`]:
    /// that one turns the relays off but keeps publishing this device's
    /// address to n0's name servers.
    pub(crate) fn builder(self) -> Builder {
        match self {
            Relays::Hosted => Endpoint::builder(presets::N0),
            Relays::None => Endpoint::builder(presets::Minimal),
        }
    }
}
