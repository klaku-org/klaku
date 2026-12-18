//! Opt-in frame accounting, for when the shell is not repainting and it is not
//! obvious which stage stopped.
//!
//! Set `KLAKU_FRAME_DEBUG=1` and a line is printed every second with the
//! per-second rate of each stage of the pipeline:
//!
//! ```text
//! [frames/s] commits=55 syncs=55 present=55 texcb=110
//! ```
//!
//! Reading it: `commits` is clients handing us buffers, `syncs` is the winit
//! thread noticing, `present` is the engine producing a frame, and `texcb` is
//! it sampling a client's texture while doing so. The stage where the numbers
//! fall off is the one that is broken. Healthy is what is shown above: every
//! commit becomes a frame, and `texcb` is a multiple of `present` because
//! every composited surface is sampled once per frame.

use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::OnceLock;
use std::time::Duration;

pub static COMMITS: AtomicU64 = AtomicU64::new(0);
pub static SYNCS: AtomicU64 = AtomicU64::new(0);
pub static PRESENTS: AtomicU64 = AtomicU64::new(0);
pub static TEXTURE_CALLBACKS: AtomicU64 = AtomicU64::new(0);

pub fn enabled() -> bool {
    // Cached: [`count`] sits on the commit and present paths, and an
    // environment lookup per frame would itself be worth measuring.
    static ENABLED: OnceLock<bool> = OnceLock::new();
    *ENABLED.get_or_init(|| std::env::var_os("KLAKU_FRAME_DEBUG").is_some())
}

#[inline]
pub fn count(counter: &AtomicU64) {
    if enabled() {
        counter.fetch_add(1, Ordering::Relaxed);
    }
}

/// Reports rates once a second until the process exits.
pub fn spawn() {
    if !enabled() {
        return;
    }
    std::thread::spawn(|| {
        let counters = [
            ("commits", &COMMITS),
            ("syncs", &SYNCS),
            ("present", &PRESENTS),
            ("texcb", &TEXTURE_CALLBACKS),
        ];
        let mut last = [0u64; 4];
        loop {
            std::thread::sleep(Duration::from_secs(1));
            let mut line = String::from("[frames/s]");
            for (i, (name, counter)) in counters.iter().enumerate() {
                let now = counter.load(Ordering::Relaxed);
                line.push_str(&format!(" {name}={}", now - last[i]));
                last[i] = now;
            }
            eprintln!("{line}");
        }
    });
}
