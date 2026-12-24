{
  description = "Klaku: a family of small Flutter apps, a design system, and a Linux desktop";

  inputs = {
    # Flutter tracks unstable, so projects on the same machine can
    # share one SDK in the store.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Nix-built binaries can't reach the host GPU driver on their own; without
    # this the Linux build dies in EGL.
    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Rust with the standard library built for Android, which nixpkgs'
    # rustc lacks, for Klaku Connect's service on the phone (connectd/).
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixgl, rust-overlay }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ rust-overlay.overlays.default ];
            # The Android SDK is unfree, and Google's licence has to be
            # accepted to build it.
            config = {
              allowUnfree = true;
              android_sdk.accept_license = true;
            };
          };
          inherit (pkgs) lib;
          flutter = pkgs.flutter347;

          # Google ships no Android SDK for Linux on ARM.
          withAndroid = system != "aarch64-linux";

          # What this Flutter builds Android with: compileSdk and targetSdk
          # 36 and its NDK (flutter_tools' FlutterExtension.kt). The SDK is
          # read-only in the store, so Gradle cannot fetch anything missing.
          android = pkgs.androidenv.composeAndroidPackages {
            platformVersions = [ "35" "36" ];
            buildToolsVersions = [ "35.0.0" "36.0.0" ];
            includeNDK = true;
            ndkVersions = [ "28.2.13676358" ];
            cmakeVersions = [ "3.22.1" ];
          };
          androidSdk = "${android.androidsdk}/libexec/android-sdk";

          # Rust, the version nixpkgs' rustc is so the compositor builds as
          # it did, with the standard library for the phones' ABIs as well.
          rust = pkgs.rust-bin.stable.${pkgs.rustc.version}.default.override {
            extensions = [ "clippy" "rustfmt" "rust-src" ];
            targets = [ "aarch64-linux-android" "armv7-linux-androideabi" "x86_64-linux-android" ];
          };

          # `klaku-connect`: Klaku Connect's service and its command line
          # (connectd/), built and run from the working tree.
          connectCli = pkgs.writeShellApplication {
            name = "klaku-connect";
            runtimeInputs = [ pkgs.gitMinimal ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              exec cargo run --quiet --manifest-path "$root/connectd/Cargo.toml" --bin klaku-connect -- "$@"
            '';
          };

          # nixGLIntel is the Mesa wrapper (Intel, AMD, nouveau).
          nixGLIntel = nixgl.packages.${system}.nixGLIntel;

          # The engine the desktop's compositor embeds, pinned to this
          # Flutter's revision; see apps/desktop.
          flutterEngine = pkgs.callPackage ./nix/flutter-engine.nix { inherit flutter; };
          desktopRun = pkgs.callPackage ./nix/desktop-run.nix { inherit nixGLIntel; };

          # What the compositor (compositor/) builds and links against: the
          # engine, EGL and GLES, Wayland, xkbcommon, and bindgen's clang.
          compositorInputs = [
            pkgs.pkg-config
            pkgs.rustPlatform.bindgenHook
            # The shell's API (compositor/src/api.rs), bridged into Dart; the
            # codegen reads the crate through cargo expand, and is the version
            # the crate and the Dart package are pinned to.
            pkgs.flutter_rust_bridge_codegen
            pkgs.cargo-expand
            pkgs.libGL
            pkgs.wayland
            pkgs.libxkbcommon
            # Clients to try it with, and to see what they are told.
            pkgs.foot
            pkgs.wayland-utils
            pkgs.wev
          ];

          # `klaku-agent`: the agent's side of an app open to agents; see
          # packages/klaku_agent.
          agentCli = pkgs.writeShellApplication {
            name = "klaku-agent";
            runtimeInputs = [ pkgs.gitMinimal ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              cd "$root/packages/klaku_agent"
              exec dart run --verbosity=error klaku_agent:klaku "$@"
            '';
          };

          # `klaku-dev`: the apps and the desktop run from the working tree,
          # and new apps made in it.
          devCli = pkgs.writeShellApplication {
            name = "klaku-dev";
            runtimeInputs = [ pkgs.gitMinimal pkgs.gnused pkgs.util-linux ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ nixGLIntel desktopRun ];
            text = ''
              usage() {
                cat <<'EOF'
              klaku dev <command> [arguments]

                run <app> [flutter run's arguments]
                               the app in apps/<app>, run on this desktop
                desktop [--with CLIENTS] [--no-attach] [--release-rust]
                               the desktop nested in a window, with hot reload;
                               `klaku dev desktop --help` says more
                web [flutter run's arguments]
                               the desktop in a browser, at localhost:8090
                               (or $KLAKU_WEB_PORT), with hot reload
                site [flutter run's arguments]
                               klaku.org at localhost:8080, with reload, and
                               the desktop in a browser as web serves it,
                               which the site's links open
                new-app <id> "<Title>" [--android] [--web]
                               a new app in apps/<id>; see the new-app skill
              EOF
              }

              root="$(git rev-parse --show-toplevel)"

              # The desktop in a browser, served with hot reload.
              web() {
                cd "$root/apps/desktop"
                port="''${KLAKU_WEB_PORT:-8090}"
                echo "the desktop will be at http://localhost:$port"
                flutter run -d web-server --web-port "$port" -t lib/main_web.dart "$@"
              }

              command="''${1:-}"
              [ $# -gt 0 ] && shift
              case "$command" in
                run)
                  app="''${1:-}"
                  [ $# -gt 0 ] && shift
                  if [ -z "$app" ] || [ ! -f "$root/apps/$app/pubspec.yaml" ]; then
                    echo "klaku dev run: no app called '$app' in apps/" >&2
                    exit 64
                  fi
                  cd "$root/apps/$app"
                  # NixOS provides the host driver itself; nixGL there brings a
                  # second Mesa that fails in EGL.
                  if [ -d /run/opengl-driver ] || ! command -v nixGLIntel >/dev/null; then
                    exec flutter run -d linux "$@"
                  fi
                  exec nixGLIntel flutter run -d linux "$@"
                  ;;
                desktop)
                  command -v klaku-desktop-run >/dev/null \
                    || { echo "klaku dev desktop: the desktop runs only on Linux" >&2; exit 1; }
                  exec klaku-desktop-run "$@"
                  ;;
                web) web "$@" ;;
                site)
                  cd "$root/site"
                  [ -d node_modules ] || npm install
                  # The site in the background, in a process group of its own
                  # that is stopped by its id when this exits, each of its lines
                  # marked. The desktop in front, where Ctrl+C and flutter
                  # run's keys (r to reload) reach it.
                  setsid npm start > >(sed -u 's/^/site: /') 2>&1 &
                  site=$!
                  trap 'kill -- -"$site" 2>/dev/null || true' EXIT
                  web "$@"
                  ;;
                new-app)
                  cd "$root"
                  exec dart tool/new_app.dart "$@"
                  ;;
                help|-h|--help) usage ;;
                *) usage >&2; exit 64 ;;
              esac
            '';
          };

          # `klaku`: every Klaku command line under one name. `klaku <command>`
          # runs `klaku-<command>`, so each stays its own program in its own
          # language, and a new one needs no change here.
          klakuCli = pkgs.writeShellApplication {
            name = "klaku";
            text = ''
              usage() {
                cat <<'EOF'
              klaku <command> [arguments]

                agent     reads, sees and acts on the Klaku apps open to agents
                connect   Klaku Connect's service, this device and the devices
                          paired with it
                dev       runs the apps and the desktop from this working tree,
                          and makes new apps

              `klaku <command> --help` says more. `klaku <command>` runs
              klaku-<command>, so any klaku-<command> on the PATH is one.
              EOF
              }

              case "''${1:-}" in
                "") usage >&2; exit 64 ;;
                help|-h|--help) usage ;;
                *)
                  command="klaku-$1"
                  shift
                  command -v "$command" >/dev/null \
                    || { echo "klaku: no command '$command', see klaku --help" >&2; exit 64; }
                  exec "$command" "$@"
                  ;;
              esac
            '';
          };
        in
        {
          default = pkgs.mkShell ({
            # Node is for the website in site/ (11ty); cocogitto checks commit
            # messages and versions each app and package (cog.toml).
            nativeBuildInputs = [ flutter pkgs.nodejs pkgs.cocogitto klakuCli agentCli devCli rust pkgs.rust-analyzer connectCli ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux ([ nixGLIntel ] ++ compositorInputs)
              # scrcpy shows the phone in a window, to watch and tap it from here.
              # cargo-ndk builds connectd's Android library with the SDK's NDK.
              ++ lib.optionals withAndroid [ android.platform-tools pkgs.jdk21 pkgs.scrcpy pkgs.cargo-ndk ];

            # Plain `dart` finds the Flutter SDK only through this.
            FLUTTER_ROOT = "${flutter}";
          } // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            # The compositor's build.rs links the engine from here (not
            # FLUTTER_ENGINE, which the flutter tool takes as an engine to
            # build with).
            KLAKU_FLUTTER_ENGINE = "${flutterEngine}";
            # The browser site/scripts/screenshots.mjs drives, built for
            # this nixpkgs' Playwright, whose version site/package.json pins
            # playwright-core to.
            PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
            PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
          } // {
            # The checks before a commit, in .githooks; blame past the formatting.
            shellHook = ''
              git config core.hooksPath .githooks 2>/dev/null || true
              git config blame.ignoreRevsFile .git-blame-ignore-revs 2>/dev/null || true
            '';
          } // lib.optionalAttrs withAndroid {
            ANDROID_HOME = androidSdk;
            ANDROID_SDK_ROOT = androidSdk;
            ANDROID_NDK_HOME = "${androidSdk}/ndk/28.2.13676358";
            JAVA_HOME = pkgs.jdk21.home;
            # scrcpy brings an adb of its own; two versions kill each other's
            # server, and with it `flutter run`'s. It takes the SDK's from here.
            ADB = "${android.platform-tools}/bin/adb";
            # Gradle's own aapt2 comes from Maven, built for a usual Linux
            # that NixOS is not; the SDK's runs.
            GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/build-tools/36.0.0/aapt2";
          });
        });

      # What others can build or run: `nix build .#flutter-engine`.
      packages = nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system:
        let pkgs = nixpkgs.legacyPackages.${system}; in {
          flutter-engine = pkgs.callPackage ./nix/flutter-engine.nix { flutter = pkgs.flutter347; };
        });

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixpkgs-fmt);
    };
}
