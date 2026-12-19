import 'package:file/file.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart' show KPage;

import '../../data/repositories/note_store.dart';
import '../../data/services/note_files.dart';
import '../core/fixed_note_host.dart';
import '../core/notes_theme.dart';
import '../note/note_page.dart';
import '../note/note_view_model.dart';

/// The notes in one folder, for an app that shows them among other files, as
/// Klaku Files does: a note is opened where that app shows it, edited there,
/// and kept as Klaku Notes keeps it, named for its title and colored in the
/// folder's layout.
class NoteFolder {
  NoteFolder._(this._store);

  /// Opens the notes in [folder] on [fs], following them as they change on
  /// disk. Nothing in the folder is renamed by opening it.
  static Future<NoteFolder> open(FileSystem fs, String folder) async => NoteFolder._(
    await NoteStore.open(NoteFiles(fs: fs, folder: folder))
      ..watchFolder(),
  );

  final NoteStore _store;

  /// The folder, as an absolute path.
  String get folder => _store.folder;

  /// The note in the file at [path], or null if that isn't a note in this
  /// folder. [onClose] is called when the note asks to be closed: by its close
  /// button, by Escape, or by being deleted.
  Future<OpenNote?> note(String path, {required VoidCallback onClose}) async {
    final id = await _store.noteAt(path);
    return id == null ? null : OpenNote._(_store, id, onClose: onClose);
  }

  /// A new, empty note, which is written to a file once it has text. See
  /// [note] for [onClose].
  OpenNote create({required VoidCallback onClose}) => OpenNote._(_store, _store.create().id, onClose: onClose);

  /// Writes whatever is still pending and stops following the folder. Each
  /// [OpenNote] from it is to be disposed of first.
  Future<void> close() async {
    await _store.flush();
    _store.dispose();
  }
}

/// One note open in another app, drawn by [build] at whatever size it is
/// given, or by [buildPage] as a page. Notifies listeners when its [path]
/// changes.
class OpenNote extends ChangeNotifier {
  OpenNote._(this._store, this._id, {required this.onClose})
    : _view = NoteViewModel(book: _store, id: _id, host: const FixedNoteHost(), autofocus: true) {
    _path = _store.pathOf(_id);
    _store.addListener(_changed);
  }

  final NoteStore _store;
  final String _id;
  final NoteViewModel _view;

  /// Asks the app to close the note.
  final VoidCallback onClose;

  /// Keeps the note's editor, its caret and focus, when the app draws it in
  /// another place, as when the tile it is in is renamed with its title.
  final _key = GlobalKey();

  String? _path;

  /// The note's file, or null while it has no text. It changes as the file is
  /// renamed for the note's title, and is null again once the note is emptied
  /// or deleted.
  String? get path => _path;

  void _changed() {
    final path = _store.pathOf(_id);
    if (path == _path) return;
    _path = path;
    notifyListeners();
  }

  /// The note, with its commands always shown, filling the space it is given.
  Widget build() => KeyedSubtree(
    key: _key,
    child: CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
      child: NotePage(viewModel: _view, onDelete: _delete, onClose: onClose),
    ),
  );

  /// The note as a page of its own, as on a phone: its paper fills the page,
  /// which gives way to the keyboard. Drawn by this or by [build], not both.
  Widget buildPage() => ListenableBuilder(
    listenable: _view,
    builder: (context, page) => KPage(background: _view.note?.color.swatchIn(context).paper, child: page!),
    child: build(),
  );

  Future<void> _delete() async {
    await _store.delete(_id);
    onClose();
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    _view.dispose();
    // Never written, so nothing to keep: forgotten here too.
    if (_store[_id]?.isEmpty ?? false) _store.delete(_id);
    super.dispose();
  }
}
