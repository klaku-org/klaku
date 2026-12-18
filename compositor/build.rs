use std::env;
use std::path::PathBuf;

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
}
