import 'package:flutter/widgets.dart';
import 'package:klaku_files/files.dart';
import 'package:klaku_notes/notes.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'data/services/hosted_source.dart';

/// Opens Files and Notes in [windows] over one in-memory home: Files shows it,
/// and Notes keeps its notes in it and opens those Files opens. Returns Files,
/// still to be started at a folder.
Future<FolderViewModel> openFilesAndNotes(HostedSource windows) async {
  final opener = _Opener();
  final environment = await FilesEnvironment.sample(opener: opener);
  final notes = opener.notes = await SampleNotes.start(
    windows.platform('org.klaku.Notes'),
    fs: environment.files.fs,
    folder: '${environment.home}/Notes',
  );
  final files = FolderViewModel(environment);
  windows
    ..open(
      HostedApp(
        appId: 'org.klaku.Files',
        title: 'Files',
        size: const Size(860, 560),
        build: (window) => KlakuFilesApp(viewModel: files, window: window, density: KDensity.compact),
      ),
    )
    ..run(notes.app);
  return files;
}

/// What Files opens in the page: a note in Notes, and Notes' own entry starts
/// a note. Nothing else here has an app to open it.
class _Opener implements Opener {
  late final SampleNotes notes;

  @override
  Future<void> open(String path) async {
    final name = path.substring(path.lastIndexOf('/') + 1);
    if (name.endsWith('.md') || name.endsWith('.txt')) return notes.open(path);
    if (name == 'Notes.desktop') return notes.newNote();
    throw OpenFailure('nothing on this page opens $name');
  }
}
