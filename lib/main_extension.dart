import 'package:flutter/widgets.dart';
import 'package:remote_embedder/remote_embedder.dart';

import 'src/data/repositories/extension_note_book.dart';
import 'src/data/services/chrome_extension_storage.dart';
import 'src/ui/core/theme.dart';
import 'src/ui/extension/page_note.dart';
import 'src/ui/extension/page_note_host.dart';

/// The browser extension's engine: one Flutter app in an offscreen document,
/// drawing every sticky note on every open page.
///
/// Each note on a page is a `<remote-flutter-view view="note" key="<id>">`,
/// which is an engine view of its own, so this builds one note per view and
/// tells them apart by key. Build with:
///
///     dart run remote_embedder build --flutter-arg=--target=lib/main_extension.dart
void main() {
  final book = ExtensionNoteBook(const ChromeExtensionStorage());
  final host = PageNoteHost();
  runWidget(
    RemoteViewApp(
      builder: (context) {
        final id = RemoteEmbedder.viewKey(context);
        if (id == null) return const SizedBox.shrink();
        return themedApp(PageNote(key: ValueKey(id), book: book, host: host, id: id));
      },
    ),
  );
}
