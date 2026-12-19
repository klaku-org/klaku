import 'package:flutter/foundation.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../domain/note.dart';
import '../core/fixed_note_host.dart';
import '../note/note_view_model.dart';
import '../notes_list/notes_list_view_model.dart';
import '../settings/settings_view_model.dart';

/// The phone app's pages: the notes list, always, with one note or the settings
/// on top.
///
/// The list is home. A note opens on top of it and returns to it; as on the
/// desktop, a note closed without text is never written.
class MobileAppViewModel extends ChangeNotifier {
  MobileAppViewModel({required this._store, required this.settings, required this._changeNotesFolder})
    : list = NotesListViewModel(store: _store) {
    _store.addListener(_closeVanished);
  }

  final NoteStore _store;

  /// The app's settings, which every page draws with.
  final SettingsStore settings;

  /// Writes everything pending and restarts the app over the notes in a folder.
  final Future<void> Function(String path) _changeNotesFolder;

  final NotesListViewModel list;

  NoteViewModel? _note;
  SettingsViewModel? _settingsPage;

  /// The note open on top of the list, if any.
  NoteViewModel? get note => _note;

  /// The settings page, while it's open.
  SettingsViewModel? get settingsPage => _settingsPage;

  String get notesFolder => _store.folder;

  /// Creates a new note in the default color from settings.
  void newNote() => _show(_store.create(color: settings.settings.defaultColor), autofocus: true);

  void openNote(String id) {
    final note = _store[id];
    if (note != null) _show(note);
  }

  void _show(Note note, {bool autofocus = false}) {
    if (_note?.id == note.id) return;
    _putAway();
    _store.setOpen(note.id, open: true);
    _note = NoteViewModel(book: _store, id: note.id, host: const FixedNoteHost(), autofocus: autofocus);
    notifyListeners();
  }

  /// Returns to the list. An empty note isn't kept.
  void closeNote() {
    if (_note == null) return;
    _putAway();
    notifyListeners();
  }

  void _putAway() {
    final note = _note;
    if (note == null) return;
    _note = null;
    note.dispose();
    if (_store[note.id]?.isEmpty ?? false) {
      _store.delete(note.id);
    } else {
      _store.setOpen(note.id, open: false);
    }
  }

  Future<void> deleteNote(String id) async {
    if (_note?.id == id) {
      _note!.dispose();
      _note = null;
      notifyListeners();
    }
    await _store.delete(id);
  }

  void showSettings() {
    if (_settingsPage != null) return;
    _settingsPage = SettingsViewModel(
      settings: settings,
      notesFolder: notesFolder,
      changeNotesFolder: _changeNotesFolder,
    );
    notifyListeners();
  }

  void closeSettings() {
    final page = _settingsPage;
    if (page == null) return;
    _settingsPage = null;
    notifyListeners();
    page.dispose();
  }

  /// Closes the note page if the note was deleted outside the app, e.g. by a
  /// sync tool.
  void _closeVanished() {
    final note = _note;
    if (note == null || _store[note.id] != null) return;
    _note = null;
    notifyListeners();
    note.dispose();
  }

  @override
  void dispose() {
    _store.removeListener(_closeVanished);
    _note?.dispose();
    _settingsPage?.dispose();
    list.dispose();
    super.dispose();
  }
}
