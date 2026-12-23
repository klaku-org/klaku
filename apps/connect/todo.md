# Klaku Connect: open work

- **Starting the service tried on a phone.** It now goes through what
  Pigeon generates (`pigeons/service.dart`), built but not yet run on a
  phone.
- **Scanning without ML Kit.** `mobile_scanner` reads codes on Android
  with Google's ML Kit, which is not free software and adds its model to
  the APK. Replace it with CameraX and ZXing in Kotlin, behind the same
  `ConnectEnvironment.scanner`, so only `lib/src/data/services` changes.
- **An icon of its own.** It has the calculator's launcher icon.
- **Its size.** The service is about 16 MB a phone ABI, and the APK packs
  three, so it is near 95 MB, and ML Kit's model brings it to 117 MB
  (see scanning above); cargo-ndk also copies two of Iroh's own
  libraries beside it, which nothing loads. Building per ABI
  (`--split-per-abi`), or only arm64 for the phone, would cut most of it.
