# The Flutter engine as a library for an embedder, libflutter_engine.so,
# at the revision of the Flutter the flake builds with: the shell's kernel
# is compiled by that Flutter and runs only on its engine. A mismatch does
# not fail at link time but as a crash inside the engine, so the revision
# is read from the SDK, and a Flutter update without a hash here fails at
# evaluation instead.
#
# Google publishes this library for debug (JIT) builds alone; a release
# engine is to be built from source.
{ lib, stdenvNoCC, fetchzip, flutter }:

let
  revision = flutter.engineVersion;
  arch = {
    x86_64-linux = "x64";
    aarch64-linux = "arm64";
  }.${stdenvNoCC.hostPlatform.system}
    or (throw "flutter-engine: no embedder engine for ${stdenvNoCC.hostPlatform.system}");

  # By engine revision, then architecture: `nix store prefetch-file --unpack`
  # of the URL below gives a new one.
  hashes = {
    "06a2e2a110089dff50fe635cffd2a61e1b24fbcd" = {
      x64 = "sha256-84P3zZEJ6VJx4KSc0/ehWVBXHUpH1aG7PJR8/tLMFtE=";
      arm64 = "sha256-e8e78pNZzF1HQ3NotbjRay+zmAGkQdIMV99qiaNna/4=";
    };
  };

  archive = fetchzip {
    url = "https://storage.googleapis.com/flutter_infra_release/flutter/${revision}/linux-${arch}/linux-${arch}-embedder.zip";
    hash = hashes.${revision}.${arch}
      or (throw "flutter-engine: no hash for engine ${revision} (linux-${arch}); add it in nix/flutter-engine.nix");
    stripRoot = false;
  };
in
stdenvNoCC.mkDerivation {
  pname = "flutter-engine-embedder";
  version = "${flutter.version}-debug";
  src = archive;

  installPhase = ''
    runHook preInstall
    install -Dm755 libflutter_engine.so $out/lib/libflutter_engine.so
    install -Dm644 flutter_embedder.h $out/include/flutter_embedder.h
    # The ICU data the engine reads at start, from the same Flutter.
    install -Dm644 ${flutter}/bin/cache/artifacts/engine/linux-${arch}/icudtl.dat $out/share/icudtl.dat
    runHook postInstall
  '';

  passthru = { inherit revision; };

  meta = {
    description = "The Flutter engine for an embedder, at the flake's Flutter's revision";
    homepage = "https://github.com/flutter/engine";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
