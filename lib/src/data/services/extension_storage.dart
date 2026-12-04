/// The browser extension's storage, as the engine can reach it.
///
/// The engine runs in an offscreen document, which can message the
/// extension's service worker but cannot reach `chrome.storage` itself.
/// [ChromeExtensionStorage] is the real one; this interface keeps
/// `dart:js_interop` out of everything that only needs to read and write.
abstract interface class ExtensionStorage {
  /// The words and colour name stored for [id]; empty and null for a note
  /// that has none yet.
  Future<({String text, String? color})> read(String id);

  Future<void> write(String id, {required String text, required String color});

  /// Takes the note out of storage. The page hears about it from storage and
  /// removes the frame.
  Future<void> delete(String id);

  /// Puts a new note on the same page, just below and to the right of [id].
  Future<void> spawnBeside(String id);
}
