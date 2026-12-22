//! Klaku Connect's service on Android, started and stopped by the app's
//! foreground service (`org.klaku.connect.Native`) through JNI.
//!
//! The service listens on the abstract socket `klaku-connect`, which any
//! app on the phone can reach, so each caller is checked: the app itself,
//! or an app Kotlin says is signed with Klaku's key.

#[cfg(target_os = "android")]
mod android;
