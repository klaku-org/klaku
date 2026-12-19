//! Raw bindings to `flutter_embedder.h`, generated at build time.
//!
//! Nothing else in the crate should expose these types outward; they exist to
//! be wrapped by `engine.rs`.
#![allow(non_upper_case_globals)]
#![allow(non_camel_case_types)]
#![allow(non_snake_case)]
#![allow(dead_code)]
#![allow(clippy::undocumented_unsafe_blocks)]

include!(concat!(env!("OUT_DIR"), "/embedder.rs"));
