import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../domain/note.dart';
import '../note/note_view_model.dart';
import '../notes_list/notes_list_view_model.dart';
import '../settings/settings_view_model.dart';
import 'page_note_host.dart';

/// The phone app's pages: the notes list always, and over it one note or the
/// settings.
///
/// The list is home. A note opens over it and goes back to it; as on the
/// desktop, a note closed with no words was never written.
class MobileAppViewModel extends ChangeNotifier {
  MobileAppViewModel({
    required this._store,
    required this.settings,
    required this._changeNotesFolder,
  }) : list = NotesListViewModel(store: _store) {
    _store.addListener(_closeVanished);
  }

  final NoteStore _store;

  /// What the app is set to; every page draws by it.
  final SettingsStore settings;

  /// Writes everything, and runs the app over the notes in a folder.
  final Future<void> Function(Directory dir) _changeNotesFolder;

  final NotesListViewModel list;

  NoteViewModel? _note;
  SettingsViewModel? _settingsPage;

  /// The note open over the list, if one is.
  NoteViewModel? get note => _note;

  /// The settings, while they are open.
  SettingsViewModel? get settingsPage => _settingsPage;

  /// The folder the notes are in.
  Directory get notesFolder => _store.folder;

  /// A new note, in the colour the settings give new notes.
  void newNote() => _show(_store.create(color: settings.settings.defaultColor), autofocus: true);

  void openNote(String id) {
    final note = _store[id];
    if (note != null) _show(note);
  }

  void _show(Note note, {bool autofocus = false}) {
    if (_note?.id == note.id) return;
    _putAway();
    _store.setOpen(note.id, open: true);
    _note = NoteViewModel(book: _store, id: note.id, host: const PageNoteHost(), autofocus: autofocus);
    notifyListeners();
  }

  /// Back to the list. An empty note is not kept.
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

  /// A note deleted outside the app, by a sync for one, closes its page.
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
