import 'package:flutter/foundation.dart';

import '../../data/repositories/note_store.dart';
import '../../data/repositories/settings_store.dart';
import '../../domain/note.dart';
import '../core/fixed_note_host.dart';
import '../note/note_view_model.dart';
import '../settings/settings_view_model.dart';

/// The phone app: a note to take down, new when the app starts, with the
/// settings over it.
///
/// Notes are found and opened in Klaku Files, the phone's home; here one is
/// written. Closing it leaves the app, and as on the desktop, a note closed
/// without text is never written. New note starts another in its place.
class MobileAppViewModel extends ChangeNotifier {
  MobileAppViewModel({
    required this._store,
    required this.settings,
    required this._changeNotesFolder,
    required this._leave,
  }) {
    _store.addListener(_closeVanished);
    newNote();
  }

  final NoteStore _store;

  /// The app's settings, which every page draws with.
  final SettingsStore settings;

  /// Writes everything pending and restarts the app over the notes in a folder.
  final Future<void> Function(String path) _changeNotesFolder;

  /// Leaves the app, once the note is closed.
  final VoidCallback _leave;

  NoteViewModel? _note;
  SettingsViewModel? _settingsPage;

  /// The note being written. Null only once it has been closed, as the app
  /// leaves.
  NoteViewModel? get note => _note;

  /// The settings page, while it's open.
  SettingsViewModel? get settingsPage => _settingsPage;

  String get notesFolder => _store.folder;

  /// Starts a new note in the default color from settings, in place of the
  /// one open.
  void newNote() => _show(_store.create(color: settings.settings.defaultColor));

  void _show(Note note) {
    _putAway();
    _store.setOpen(note.id, open: true);
    _note = NoteViewModel(book: _store, id: note.id, host: const FixedNoteHost(), autofocus: true);
    notifyListeners();
  }

  /// Closes the note, and so the app. An empty note isn't kept.
  void closeNote() {
    _putAway();
    notifyListeners();
    _leave();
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

  /// Deletes note [id], and leaves the app if it was the one open.
  Future<void> deleteNote(String id) async {
    final open = _note?.id == id;
    if (open) {
      _note!.dispose();
      _note = null;
      notifyListeners();
    }
    await _store.delete(id);
    if (open) _leave();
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

  /// Leaves the app if the note was deleted outside it, e.g. by a sync tool or
  /// in Files.
  void _closeVanished() {
    final note = _note;
    if (note == null || _store[note.id] != null) return;
    _note = null;
    notifyListeners();
    note.dispose();
    _leave();
  }

  @override
  void dispose() {
    _store.removeListener(_closeVanished);
    _note?.dispose();
    _settingsPage?.dispose();
    super.dispose();
  }
}
