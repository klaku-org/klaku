# klaku_compositor

The Klaku desktop's **compositor**, in Rust on
Smithay: it embeds the Flutter engine, which draws the desktop
(`apps/desktop`), and serves Wayland clients, each window a texture in
it. Three threads that meet at mutexes: winit's (the window, input, the
engine's platform tasks), Wayland's (`src/wayland/`) and the engine's
raster thread (`src/textures.rs`). The shell calls it directly, through an API
defined in Rust (`src/api.rs`) that flutter_rust_bridge generates both
sides of (`flutter_rust_bridge_codegen generate` after changing it); input
is routed here, against the
rectangles the shell shows, never through Dart. The engine is the flake's
(`nix/flutter-engine.nix`). Run with `klaku-desktop-run` from the flake's
shell, which also opens a socket for pointer input (`src/synthetic.rs`)
to drag and click with in tests; how it works, and what real clients
taught it, in `README.md`.
`cargo clippy` and `cargo test` in the pre-commit hook. Open work in
`apps/desktop/todo.md`, the MVP's plan in `apps/desktop/plan.md`.
