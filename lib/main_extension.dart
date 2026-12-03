import 'package:flutter/material.dart';
import 'package:remote_embedder/remote_embedder.dart';

import 'src/extension/extension_note_book.dart';
import 'src/extension/page_note_host.dart';
import 'src/note_page.dart';
import 'src/palette.dart';
import 'src/theme.dart';

/// The browser extension's engine: one Flutter app in an offscreen document,
/// drawing every sticky note on every open page.
///
/// Each note on a page is a `<remote-flutter-view view="note" key="<id>">`,
/// which is an engine view of its own, so this builds one note per view and
/// tells them apart by key. Build with:
///
///     dart run remote_embedder build --flutter-arg=--target=lib/main_extension.dart
void main() {
  final book = ExtensionNoteBook();
  final host = PageNoteHost();
  runWidget(
    RemoteViewApp(
      builder: (context) {
        final id = RemoteEmbedder.viewKey(context);
        if (id == null) return const SizedBox.shrink();
        return themedApp(_PageNote(book: book, host: host, id: id));
      },
    ),
  );
}

class _PageNote extends StatelessWidget {
  const _PageNote({required this.book, required this.host, required this.id});

  final ExtensionNoteBook book;
  final PageNoteHost host;
  final String id;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: book.load(id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ColoredBox(
            color: NoteColor.yellow.paper,
            child: Center(child: Text("Couldn't load this note.\n${snapshot.error}", textAlign: TextAlign.center)),
          );
        }
        // Blank paper for the moment it takes to fetch the words.
        if (!snapshot.hasData) return ColoredBox(color: NoteColor.yellow.paper);
        return NotePage(
          store: book,
          id: id,
          host: host,
          autofocus: snapshot.data!.isEmpty,
          onNew: () => book.addBeside(id),
          onDelete: () => book.delete(id),
        );
      },
    );
  }
}
