import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart' show KSwatchName;
import 'package:klaku_window/klaku_window.dart' show WindowPlatform;

import 'data/repositories/note_store.dart';
import 'data/repositories/settings_store.dart';
import 'data/services/environment.dart';
import 'data/services/note_files.dart';
import 'data/services/settings_file.dart';
import 'ui/app/app.dart';
import 'ui/app/app_view_model.dart';

/// The desktop app unchanged, over sample notes kept in memory, its windows
/// those of a shell hosting it, as Klaku Desktop does in a page: the web demo.
/// Nothing typed here leaves the page, and nothing persists.
class SampleNotes {
  SampleNotes._(this._app);

  /// Writes the sample notes to [folder] on [fs], a home another app shares,
  /// as Files shares its own in the desktop's demo, or a file system of the
  /// app's own when null; then starts the app, its windows those of
  /// [windows].
  static Future<SampleNotes> start(WindowPlatform windows, {FileSystem? fs, String folder = '/Notes'}) async {
    final files = fs ?? MemoryFileSystem();
    final notes = await _sampleNotes(files, folder);
    final environment = NotesEnvironment(
      settings: SettingsFile(files.file('/.config/klaku/notes/settings.json')),
      notesIn: (_) => notes,
      folderOf: (path) => NoteFiles(fs: files, folder: files.file(path).parent.path),
      windows: windows,
    );
    final store = await NoteStore.open(environment.notesIn(null));
    return SampleNotes._(
      NotesAppViewModel(
        store: store,
        platform: environment.windows,
        settings: await SettingsStore.open(environment.settings),
        autostart: environment.autostart,
        folderOf: environment.folderOf,
        // The page goes on when the last window closes, and the app with it.
        quit: () async {},
      ),
    );
  }

  final NotesAppViewModel _app;

  /// The app's root, which presents its windows to the shell.
  Widget get app => KlakuNotesApp(viewModel: _app, requests: const []);

  /// Opens the note in the file at [path], in any folder of the shared home,
  /// as Files asks of Notes.
  Future<void> open(String path) => _app.openPath(path);

  /// Starts a new note, as starting Notes does.
  void newNote() => _app.newNote();
}

/// A folder of sample notes at [folder] on [fs], with a layout as if the user
/// had arranged them.
Future<NoteFiles> _sampleNotes(FileSystem fs, String folder) async {
  final files = NoteFiles(fs: fs, folder: folder, layoutPath: '/.local/state/klaku/notes/notes.json');
  await fs.directory(folder).create(recursive: true);
  for (final MapEntry(key: name, value: text) in _notes.entries) {
    await files.writeNote(name, text);
  }
  await files.writeLayouts(_layouts);
  await files.updateFolderLayout((layout) {
    for (final MapEntry(key: name, value: color) in _colors.entries) {
      layout = layout.recoloured(name, color);
    }
    return layout;
  });
  return files;
}

const _notes = {
  'Welcome.md':
      '# Welcome\n'
      'Each note is a window of its own. Drag one by its bar, resize it from an edge, '
      'and close it when you are done; Files keeps every note.\n\n'
      'Start a note with # and a space to give it a title. On your computer, each note '
      'is a plain text file in ~/Notes.',
  'Groceries.md': '# Groceries\n- [ ] oat milk\n- [x] lemons\n- [ ] **bread**',
  'Markdown.md': '# Markdown\nWrite *italics*, **bold**, lists, and\n- [ ] boxes to tick',
  'Untitled 2026-12-08 09.15.md': 'Jane 07700 900123, call back Tuesday',
  'Book club.md': '# Book club\nChapters 4–6 by Thursday',
};

/// Each note's colour, as Files and Notes keep it, the default's left out.
const _colors = {
  'Groceries.md': KSwatchName.sage,
  'Markdown.md': KSwatchName.rose,
  'Untitled 2026-12-08 09.15.md': KSwatchName.sky,
  'Book club.md': KSwatchName.lilac,
};

const _layouts = <String, Object?>{
  'Welcome.md': {'open': true, 'width': 320.0, 'height': 280.0, 'x': 64.0, 'y': 56.0},
  'Groceries.md': {'open': true, 'width': 260.0, 'height': 240.0, 'x': 420.0, 'y': 150.0},
  'Markdown.md': {'open': true, 'width': 280.0, 'height': 220.0, 'x': 140.0, 'y': 390.0},
  'Untitled 2026-12-08 09.15.md': {'open': true, 'width': 240.0, 'height': 160.0, 'x': 470.0, 'y': 440.0},
  'Book club.md': {'open': false, 'width': 280.0, 'height': 280.0},
};
