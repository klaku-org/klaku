use std::env;
use std::fmt::Write as _;
use std::fs;
use std::path::{Path, PathBuf};

fn main() {
    // The flake's shell sets this to the engine pinned to its Flutter's
    // revision (nix/flutter-engine.nix): lib/libflutter_engine.so,
    // include/flutter_embedder.h and share/icudtl.dat.
    println!("cargo:rerun-if-env-changed=KLAKU_FLUTTER_ENGINE");
    let engine_dir =
        PathBuf::from(env::var("KLAKU_FLUTTER_ENGINE").expect(
            "KLAKU_FLUTTER_ENGINE is not set: build inside the flake's shell (nix develop)",
        ));
    let lib = engine_dir.join("lib");
    let header = engine_dir.join("include/flutter_embedder.h");

    // Link against the prebuilt engine, and bake in an rpath so the binary
    // finds it without LD_LIBRARY_PATH. The engine build must match the
    // Flutter SDK's engine revision exactly, which the flake holds.
    println!("cargo:rustc-link-search=native={}", lib.display());
    println!("cargo:rustc-link-lib=dylib=flutter_engine");
    println!("cargo:rustc-link-arg-bins=-Wl,-rpath,{}", lib.display());

    // The shell, in this process, finds the API it calls (src/api.rs) with
    // dlsym, which sees only an executable's dynamic symbols. Every entry
    // point flutter_rust_bridge exports is named frb_*, but for the one its
    // allo-isolate dependency exports, which hands Rust the way to post to a
    // Dart port.
    for symbol in ["frb_*", "store_dart_post_cobject"] {
        println!("cargo:rustc-link-arg-bin=klaku_compositor=-Wl,--export-dynamic-symbol={symbol}");
    }

    // The engine's ICU data, found beside it unless KLAKU_ICU_DATA says
    // otherwise at run time.
    println!(
        "cargo:rustc-env=KLAKU_DEFAULT_ICU={}",
        engine_dir.join("share/icudtl.dat").display()
    );

    // wl_egl_window_* — turns a wl_surface into something EGL can draw into.
    println!("cargo:rustc-link-lib=dylib=wayland-egl");

    // Texture upload for client buffers.
    println!("cargo:rustc-link-lib=dylib=GLESv2");

    println!("cargo:rerun-if-changed={}", header.display());

    let bindings = bindgen::Builder::default()
        .header(header.to_str().unwrap())
        // The embedder API grows fields across versions; every struct carries a
        // struct_size. Deriving Default lets us fill only what we set and leave
        // the rest zeroed, which is exactly the contract.
        .derive_default(true)
        .derive_debug(true)
        .parse_callbacks(Box::new(bindgen::CargoCallbacks::new()))
        .generate()
        .expect("failed to generate bindings for flutter_embedder.h");

    let out = PathBuf::from(env::var("OUT_DIR").unwrap());
    bindings
        .write_to_file(out.join("embedder.rs"))
        .expect("failed to write embedder bindings");

    // The key table, from the Flutter SDK the flake pins, so it always
    // matches the engine it is sent to.
    println!("cargo:rerun-if-env-changed=FLUTTER_ROOT");
    let flutter = PathBuf::from(
        env::var("FLUTTER_ROOT")
            .expect("FLUTTER_ROOT is not set: build inside the flake's shell (nix develop)"),
    );
    fs::write(
        out.join("keys.g.rs"),
        key_table(&flutter.join("dev/tools/gen_keycodes/data")),
    )
    .expect("failed to write the key table");
}

/// The character each key types on a US layout, unshifted, by Flutter's
/// physical key name: what a key types when the client hasn't been told
/// otherwise. Flutter's logical key names don't map to these (its `Quote` is
/// `"`).
const US_LAYOUT: &[(&str, char)] = &[
    ("Backquote", '`'),
    ("Minus", '-'),
    ("Equal", '='),
    ("BracketLeft", '['),
    ("BracketRight", ']'),
    ("Backslash", '\\'),
    ("Semicolon", ';'),
    ("Quote", '\''),
    ("Comma", ','),
    ("Period", '.'),
    ("Slash", '/'),
    ("Space", ' '),
];

/// The US-layout character for the key Flutter calls `name`, if it types one.
fn us_character(name: &str) -> Option<char> {
    if let Some(&(_, c)) = US_LAYOUT.iter().find(|(n, _)| *n == name) {
        return Some(c);
    }
    let rest = name
        .strip_prefix("Key")
        .or_else(|| name.strip_prefix("Digit"))?;
    let mut chars = rest.chars();
    match (chars.next(), chars.next()) {
        (Some(c), None) if c.is_ascii_alphanumeric() => Some(c.to_ascii_lowercase()),
        _ => None,
    }
}

/// Generates `src/keys.rs`'s `KEYS` table as Rust source: every key for which
/// Flutter has both a Linux (evdev) code and a USB HID usage, sorted by evdev
/// code, with its logical id when it doesn't type a character.
fn key_table(data: &Path) -> String {
    let read = |file: &str| -> serde_json::Value {
        let path = data.join(file);
        println!("cargo:rerun-if-changed={}", path.display());
        serde_json::from_str(&fs::read_to_string(&path).expect("Flutter's key data is missing"))
            .expect("Flutter's key data is not JSON")
    };
    let physical = read("physical_key_data.g.json");
    let logical = read("logical_key_data.g.json");

    let mut keys: Vec<(u64, u64, &str, u64, Option<char>)> = physical
        .as_object()
        .expect("physical key data is an object")
        .values()
        .filter_map(|key| {
            let codes = &key["scanCodes"];
            let name = key["names"]["name"].as_str()?;
            let base = us_character(name);
            let logical = match base {
                Some(_) => 0,
                None => logical[name]["value"].as_u64().unwrap_or(0),
            };
            Some((
                codes["linux"].as_u64()?,
                codes["usb"].as_u64()?,
                name,
                logical,
                base,
            ))
        })
        .collect();
    keys.sort_by_key(|key| key.0);

    let mut out = String::from("pub static KEYS: &[Key] = &[\n");
    for (evdev, physical, name, logical, base) in keys {
        writeln!(
            out,
            "    Key {{ evdev: {evdev}, physical: {physical:#x}, name: {name:?}, logical: {logical:#x}, base: {base:?} }},"
        )
        .unwrap();
    }
    out.push_str("];\n");
    out
}
