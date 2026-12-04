{
  description = "Klaku Notes — sticky notes on the desktop, one window per note, and on web pages";

  inputs = {
    # Flutter tracks unstable, same as ~/git/death-rattle, so the projects can
    # share one SDK in the store.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Nix-built binaries can't reach the host GPU driver on their own; without
    # this the Linux build dies in EGL.
    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixgl }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      devShells = forAllSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (pkgs) lib;
          flutter = pkgs.flutter347;

          # nixGLIntel is the Mesa wrapper (Intel, AMD, nouveau).
          nixGLIntel = nixgl.packages.${system}.nixGLIntel;

          notesRun = pkgs.writeShellApplication {
            name = "klaku-notes-run";
            runtimeInputs = [ pkgs.gitMinimal nixGLIntel ];
            text = ''
              root="$(git rev-parse --show-toplevel)"
              cd "$root"
              # NixOS provides the host driver itself; nixGL there brings a
              # second Mesa that fails in EGL.
              if [ -d /run/opengl-driver ]; then
                exec flutter run -d linux "$@"
              fi
              exec nixGLIntel flutter run -d linux "$@"
            '';
          };

          # The browser extension: lib/main_extension.dart built for the web
          # and assembled by remote_embedder into build/extension, which loads
          # unpacked at chrome://extensions. Extra arguments go to the build.
          notesExtension = pkgs.writeShellApplication {
            name = "klaku-notes-extension";
            runtimeInputs = [ pkgs.gitMinimal ];
            text = ''
              cd "$(git rev-parse --show-toplevel)"
              exec dart run remote_embedder build --flutter-arg=--target=lib/main_extension.dart "$@"
            '';
          };
        in
        {
          default = pkgs.mkShell {
            nativeBuildInputs = [ flutter notesExtension ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ nixGLIntel notesRun ];

            # Plain `dart` finds the Flutter SDK only through this.
            FLUTTER_ROOT = "${flutter}";
          };
        });

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixpkgs-fmt);
    };
}
