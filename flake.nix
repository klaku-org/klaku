{
  description = "Klaku — a suite of small desktop apps, starting with Klaku Notes";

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
              cd "$root/apps/notes"
              # NixOS provides the host driver itself; nixGL there brings a
              # second Mesa that fails in EGL.
              if [ -d /run/opengl-driver ]; then
                exec flutter run -d linux "$@"
              fi
              exec nixGLIntel flutter run -d linux "$@"
            '';
          };
        in
        {
          default = pkgs.mkShell {
            # Node is for the website in site/ (11ty).
            nativeBuildInputs = [ flutter pkgs.nodejs ]
              ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ nixGLIntel notesRun ];

            # Plain `dart` finds the Flutter SDK only through this.
            FLUTTER_ROOT = "${flutter}";
          };
        });

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixpkgs-fmt);
    };
}
