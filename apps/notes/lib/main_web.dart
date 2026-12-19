import 'package:file/memory.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'src/data/repositories/note_store.dart';
import 'src/data/repositories/settings_store.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/note_files.dart';
import 'src/data/services/settings_file.dart';
import 'src/desk/desk_platform.dart';
import 'src/ui/app/app.dart';
import 'src/ui/app/app_view_model.dart';

/// The web demo: the desktop app unchanged, on a simulated desktop in the page,
/// over in-memory notes. Nothing typed here leaves the page, and nothing
/// persists.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Right-click is the list's menu, not the browser's.
  await BrowserContextMenu.disableContextMenu();

  final environment = await _environment();
  final store = await NoteStore.open(environment.notesIn(null));
  late final NotesAppViewModel app;
  app = NotesAppViewModel(
    store: store,
    platform: environment.windows,
    settings: await SettingsStore.open(environment.settings),
    autostart: environment.autostart,
    // The page goes on when the last window closes: the list comes back.
    quit: () async => app.showList(),
  );
  runApp(KlakuNotesApp(viewModel: app));
}

/// The web demo's environment: everything in memory, the sample notes in their
/// folder, and windows on a desk the size of the page.
Future<NotesEnvironment> _environment() async {
  final fs = MemoryFileSystem();
  final notes = await _sampleNotes(fs);
  return NotesEnvironment(
    settings: SettingsFile(fs.file('/config/settings.json')),
    notesIn: (_) => notes,
    windows: DeskPlatform(size: _pageSize()),
  );
}

/// A folder of sample notes in memory, with a layout as if the user had
/// arranged them.
Future<NoteFiles> _sampleNotes(MemoryFileSystem fs) async {
  final files = NoteFiles(fs: fs, folder: '/Notes', layoutPath: '/state/notes.json');
  for (final MapEntry(key: name, value: text) in _notes.entries) {
    await files.writeNote(name, text);
  }
  await files.writeLayouts(_layouts);
  return files;
}

/// The page size, before anything has been laid out.
Size _pageSize() {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  return view.physicalSize / view.devicePixelRatio;
}

const _notes = {
  'Welcome.md':
      '# Welcome\n'
      'Each note is a window of its own. Drag one by its bar, resize it from an edge, '
      'and close it when you are done; the list keeps every note.\n\n'
      'Start a note with # and a space to give it a title. On your computer, each note '
      'is a plain text file in ~/Notes.',
  'Groceries.md': '# Groceries\n- [ ] oat milk\n- [x] lemons\n- [ ] **bread**',
  'Markdown.md': '# Markdown\nWrite *italics*, **bold**, lists, and\n- [ ] boxes to tick',
  'Untitled 2026-12-08 09.15.md': 'Jane 07700 900123, call back Tuesday',
  'Book club.md': '# Book club\nChapters 4–6 by Thursday',
};

const _layouts = <String, Object?>{
  'Welcome.md': {'color': 'yellow', 'open': true, 'width': 320.0, 'height': 280.0, 'x': 64.0, 'y': 56.0},
  'Groceries.md': {'color': 'green', 'open': true, 'width': 260.0, 'height': 240.0, 'x': 420.0, 'y': 150.0},
  'Markdown.md': {'color': 'pink', 'open': true, 'width': 280.0, 'height': 220.0, 'x': 140.0, 'y': 390.0},
  'Untitled 2026-12-08 09.15.md': {
    'color': 'blue',
    'open': true,
    'width': 240.0,
    'height': 160.0,
    'x': 470.0,
    'y': 440.0,
  },
  'Book club.md': {'color': 'purple', 'open': false, 'width': 280.0, 'height': 280.0},
};
