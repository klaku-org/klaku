# `klaku dev desktop`, through `klaku-desktop-run`: the desktop nested in
# a window on the desktop you are in. It builds the shell (apps/desktop)
# and the compositor, starts them with the shell open to agents, starts
# the clients asked for on the compositor's socket, and attaches `flutter
# attach` to the shell, so a change to the Dart is a hot reload with the
# clients still connected.
{ lib, writeShellApplication, gitMinimal, coreutils, gnugrep, foot, nixGLIntel
, libxkbcommon, wayland, libGL, libx11, libxcursor, libxi, libxrandr, vulkan-loader }:

writeShellApplication {
  name = "klaku-desktop-run";
  runtimeInputs = [ gitMinimal coreutils gnugrep foot nixGLIntel ];
  text = ''
    usage() {
      cat <<'EOF'
    klaku dev desktop [--with CLIENTS] [--no-attach] [--release-rust]

      --with foot,test,calculator,files,...
                     clients started on the desktop once it is up: these,
                     or any program on the PATH
      --no-attach    leave the shell running, no hot reload
      --release-rust build the compositor optimised

    Ctrl+Alt+Q in the window quits. The log is in $XDG_RUNTIME_DIR/klaku/desktop.log,
    and pointer input can be sent to $XDG_RUNTIME_DIR/klaku/input.
    EOF
    }

    clients="" attach=1 profile=debug
    while [ $# -gt 0 ]; do
      case "$1" in
        --with) clients="$2"; shift 2 ;;
        --with=*) clients="''${1#--with=}"; shift ;;
        --no-attach) attach=0; shift ;;
        --release-rust) profile=release; shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
      esac
    done

    root="$(git rev-parse --show-toplevel)"
    run_dir="''${XDG_RUNTIME_DIR:-/tmp}/klaku"
    mkdir -p "$run_dir"
    log="$run_dir/desktop.log"

    echo "building the shell..."
    (cd "$root/apps/desktop" && flutter build bundle --debug >/dev/null)

    echo "building the compositor..."
    cargo_flags=(--bins)
    [ "$profile" = release ] && cargo_flags+=(--release)
    (cd "$root/compositor" && cargo build "''${cargo_flags[@]}")
    bin="$root/compositor/target/$profile"

    # winit loads these by name at run time, so they are not in the
    # binary's own path.
    export LD_LIBRARY_PATH="${lib.makeLibraryPath [ libxkbcommon wayland libGL vulkan-loader libx11 libxcursor libxi libxrandr ]}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    export KLAKU_AGENT=1
    # Pointer input from a socket, for a test or an agent to drag with
    # (compositor/src/synthetic.rs): `move 400 300`, `down`, `up`.
    export KLAKU_INPUT_SOCKET="$run_dir/input"
    # The VM service on a port of the system's choosing, its address in
    # the log, where `flutter attach` is pointed.
    export KLAKU_ENGINE_ARGS="--vm-service-port=0 ''${KLAKU_ENGINE_ARGS:-}"

    # NixOS gives the host's driver itself; elsewhere nixGL brings Mesa.
    launch=()
    [ -d /run/opengl-driver ] || launch=(nixGLIntel)

    : > "$log"
    "''${launch[@]}" "$bin/klaku_compositor" >"$log" 2>&1 &
    compositor=$!
    trap 'kill "$compositor" 2>/dev/null || true' EXIT

    # The socket's name and the VM service's address, as the log gives them.
    socket="" vm=""
    for _ in $(seq 1 150); do
      kill -0 "$compositor" 2>/dev/null || { cat "$log" >&2; echo "the compositor stopped" >&2; exit 1; }
      socket="$(grep -oP 'wayland server on \K[^ ]+' "$log" | head -1 || true)"
      vm="$(grep -oP 'Dart VM service is listening on \K\S+' "$log" | head -1 || true)"
      [ -n "$socket" ] && { [ "$attach" = 0 ] || [ -n "$vm" ]; } && break
      sleep 0.2
    done
    [ -n "$socket" ] || { cat "$log" >&2; echo "no Wayland socket in the log" >&2; exit 1; }
    echo "the desktop is on $socket; WAYLAND_DISPLAY=$socket <app> opens an app on it"

    # A GTK app hands itself to an instance already on the session bus,
    # which opens its window on the host desktop instead, and the host's
    # portals expect protocols this compositor does not serve: no bus.
    on_desktop() {
      env WAYLAND_DISPLAY="$socket" GDK_BACKEND=wayland \
        DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent GTK_USE_PORTAL=0 GIO_USE_VFS=local \
        "$@" >>"$log" 2>&1 &
    }
    klaku_app() {
      local app="$1" bundle="$root/apps/$1/build/linux/x64/debug/bundle/klaku-$1"
      [ -x "$bundle" ] || (cd "$root/apps/$app" && flutter build linux --debug >/dev/null)
      on_desktop "$bundle"
    }
    IFS=, read -r -a wanted <<< "$clients"
    for client in "''${wanted[@]}"; do
      case "$client" in
        foot) on_desktop foot ;;
        test) on_desktop "$bin/test_client" ;;
        calculator|files) klaku_app "$client" ;;
        "") ;;
        # Anything else on the PATH: `--with gedit` in a shell that has it.
        *) if command -v "$client" >/dev/null; then on_desktop "$client"; else echo "no client called $client" >&2; fi ;;
      esac
    done

    if [ "$attach" = 1 ] && [ -n "$vm" ]; then
      cd "$root/apps/desktop"
      flutter attach -d linux --debug-url "$vm" || true
    else
      wait "$compositor"
    fi
  '';
}
