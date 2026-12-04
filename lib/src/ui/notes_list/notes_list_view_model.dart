import 'package:flutter/foundation.dart';

import '../../data/repositories/note_store.dart';
import '../../domain/note.dart';

/// The notes the list shows: every note with words, newest first, narrowed
/// to those containing the search.
class NotesListViewModel extends ChangeNotifier {
  NotesListViewModel({required this._store}) {
    _store.addListener(notifyListeners);
  }

  final NoteStore _store;
  String _query = '';

  bool get isSearching => _query.isNotEmpty;

  List<Note> get notes => [
        for (final note in _store.notes)
          if (!note.isEmpty && (_query.isEmpty || note.text.toLowerCase().contains(_query))) note,
      ];

  void search(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized == _query) return;
    _query = normalized;
    notifyListeners();
  }

  @override
  void dispose() {
    _store.removeListener(notifyListeners);
    super.dispose();
  }
}
