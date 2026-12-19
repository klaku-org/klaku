import 'package:flutter/foundation.dart';

import '../../data/repositories/note_book.dart';
import '../../domain/note.dart';
import '../../domain/note_color.dart';
import '../core/note_host.dart';

/// One note as its page shows it, in whichever [NoteHost] hosts it.
///
/// Notifies listeners when this note or its host changes, but not for other
/// notes in the book: a note is replaced whenever it changes, so identity is
/// enough to tell.
class NoteViewModel extends ChangeNotifier {
  NoteViewModel({required NoteBook book, required this.id, required this.host, this.autofocus = false})
    : _book = book,
      _note = book[id] {
    _title = _note?.title;
    _book.addListener(_onBookChanged);
    host.addListener(notifyListeners);
  }

  final NoteBook _book;
  final String id;

  /// The window or frame hosting the note. Moves and resizes go to it directly,
  /// since they need the pointer's [BuildContext].
  final NoteHost host;

  /// Whether the note opens ready for typing, e.g. a newly created note.
  final bool autofocus;

  Note? _note;
  String? _title;

  /// The note, or null once it's been deleted.
  Note? get note => _note;

  /// Whether the commands show without hovering.
  bool get isActive => host.isActive;

  /// Whether deleting should ask for confirmation: only when there's text to
  /// lose.
  bool get deleteNeedsConfirmation => !(_note?.isEmpty ?? true);

  void _onBookChanged() {
    final note = _book[id];
    if (identical(note, _note)) return;
    _note = note;
    notifyListeners();
  }

  void setText(String text) {
    _book.setText(id, text);
    final title = _book[id]?.title;
    if (title != null && title != _title) {
      _title = title;
      host.setTitle(title);
    }
  }

  void setColor(NoteColor color) => _book.setColor(id, color);

  @override
  void dispose() {
    _book.removeListener(_onBookChanged);
    host.removeListener(notifyListeners);
    super.dispose();
  }
}
