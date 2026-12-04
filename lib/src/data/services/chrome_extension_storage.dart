import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'extension_storage.dart';

@JS('chrome.runtime.sendMessage')
external JSPromise<JSAny?> _sendMessage(JSAny message);

Future<JSObject?> _send(Map<String, Object?> message) async =>
    await _sendMessage(message.jsify()!).toDart as JSObject?;

/// [ExtensionStorage] through messages to the service worker
/// (`extension/background.js`), which owns `chrome.storage`.
class ChromeExtensionStorage implements ExtensionStorage {
  const ChromeExtensionStorage();

  @override
  Future<({String text, String? color})> read(String id) async {
    final record = await _send({'type': 'sticky:read', 'id': id});
    return (
      text: record?.getProperty<JSString?>('text'.toJS)?.toDart ?? '',
      color: record?.getProperty<JSString?>('color'.toJS)?.toDart,
    );
  }

  @override
  Future<void> write(String id, {required String text, required String color}) =>
      _send({'type': 'sticky:write', 'id': id, 'text': text, 'color': color});

  @override
  Future<void> delete(String id) => _send({'type': 'sticky:delete', 'id': id});

  @override
  Future<void> spawnBeside(String id) => _send({'type': 'sticky:spawn', 'from': id});
}
