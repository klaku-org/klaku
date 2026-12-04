import 'package:flutter/material.dart';

import '../../data/repositories/extension_note_book.dart';
import '../../domain/note_color.dart';
import '../note/note_page.dart';
import '../note/note_view_model.dart';
import 'page_note_host.dart';

/// One note on a web page, once its words have been fetched.
class PageNote extends StatefulWidget {
  const PageNote({required this.book, required this.host, required this.id, super.key});

  final ExtensionNoteBook book;
  final PageNoteHost host;
  final String id;

  @override
  State<PageNote> createState() => _PageNoteState();
}

class _PageNoteState extends State<PageNote> {
  NoteViewModel? _viewModel;
  Object? _error;

  @override
  void initState() {
    super.initState();
    widget.book.load(widget.id).then(
      (note) {
        if (!mounted) return;
        setState(() {
          _viewModel = NoteViewModel(book: widget.book, id: widget.id, host: widget.host, autofocus: note.isEmpty);
        });
      },
      onError: (Object error) {
        if (mounted) setState(() => _error = error);
      },
    );
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) {
      return ColoredBox(
        color: NoteColor.yellow.paper,
        child: Center(child: Text("Couldn't load this note.\n$error", textAlign: TextAlign.center)),
      );
    }
    final viewModel = _viewModel;
    // Blank paper for the moment it takes to fetch the words.
    if (viewModel == null) return ColoredBox(color: NoteColor.yellow.paper);
    return NotePage(
      viewModel: viewModel,
      onNew: () => widget.book.addBeside(widget.id),
      onDelete: () => widget.book.delete(widget.id),
    );
  }
}
