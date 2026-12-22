# Klaku Connect: open work

- **Scanning an invitation.** Pairing shows this device's invitation as a
  QR code, but takes another's only pasted: scanning needs the camera,
  and a way to read a code from it.
- **An icon of its own.** It has the calculator's launcher icon.
- **Its size.** The service is about 16 MB a phone ABI, and the APK packs
  three, so it is near 95 MB; cargo-ndk also copies two of Iroh's own
  libraries beside it, which nothing loads. Building per ABI
  (`--split-per-abi`), or only arm64 for the phone, would cut most of it.
