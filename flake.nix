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

          # `klaku-<app>-run`: the app in apps/<app>, run on the desktop.
          appRun = app: pkgs.writeShellApplication {
            name = "klaku-${app}-run";
            runtimeInputs = [ pkgs.gitMinimal nixGLIntel ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              cd "$root/apps/${app}"
              # NixOS provides the host driver itself; nixGL there brings a
              # second Mesa that fails in EGL.
              if [ -d /run/opengl-driver ]; then
                exec flutter run -d linux "$@"
              fi
              exec nixGLIntel flutter run -d linux "$@"
            '';
          };

          # The engine the desktop's compositor embeds, pinned to this
          # Flutter's revision; see apps/desktop.
          flutterEngine = pkgs.callPackage ./nix/flutter-engine.nix { inherit flutter; };
          desktopRun = pkgs.callPackage ./nix/desktop-run.nix { inherit nixGLIntel; };

          # `klaku-desktop-web`: the desktop in a browser (apps/desktop's
          # main_web.dart), served on a fixed port for any browser to open,
          # with hot reload in the terminal. Arguments go to `flutter run`.
          desktopWeb = pkgs.writeShellApplication {
            name = "klaku-desktop-web";
            runtimeInputs = [ pkgs.gitMinimal ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              cd "$root/apps/desktop"
              port="''${KLAKU_WEB_PORT:-8090}"
              echo "the desktop will be at http://localhost:$port"
              exec flutter run -d web-server --web-port "$port" -t lib/main_web.dart "$@"
            '';
          };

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
            desktopRun
          ];

          # `klaku`: the agent's side of an app open to agents; see
          # packages/klaku_agent.
          agentCli = pkgs.writeShellApplication {
            name = "klaku";
            runtimeInputs = [ pkgs.gitMinimal ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              cd "$root/packages/klaku_agent"
              exec dart run --verbosity=error klaku_agent:klaku "$@"
            '';
          };
        in
        {
          default = pkgs.mkShell ({
            # Node is for the website in site/ (11ty); cocogitto checks commit
            # messages and versions each app and package (cog.toml).
            nativeBuildInputs = [ flutter pkgs.nodejs pkgs.cocogitto agentCli desktopWeb rust pkgs.rust-analyzer connectCli ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux ([ nixGLIntel (appRun "calculator") (appRun "connect") (appRun "keyboard") (appRun "files") ] ++ compositorInputs)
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
