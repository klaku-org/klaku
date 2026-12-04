// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:io';

import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/widgets.dart';

import 'src/data/repositories/note_store.dart';
import 'src/data/repositories/settings_store.dart';
import 'src/data/services/app_dirs.dart';
import 'src/data/services/autostart.dart';
import 'src/data/services/note_files.dart';
import 'src/data/services/settings_file.dart';
import 'src/data/services/single_instance.dart';
import 'src/data/services/window_platform.dart';
import 'src/ui/app/app.dart';
import 'src/ui/app/app_view_model.dart';

/// `klaku-notes` brings up the notes list; `klaku-notes --new` starts a note;
/// `klaku-notes ~/Notes/Groceries.md` opens that note. Each goes to the app
/// already running over the same notes, if there is one.
Future<void> main(List<String> args) async {
  // The windowing API is gated on a flag the Flutter tool sets only on the
  // master channel. It is a plain framework variable, and nothing in the
  // engine checks it, so a stable SDK can turn it on here.
  isWindowingEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();

  await AppDirs.adoptOldLocations();
  final settings = await SettingsStore.open(SettingsFile.locate());
  final files = NoteFiles.locate(chosen: settings.settings.notesDir);
  // At login (`--restore`) the app asks for nothing: only the notes left open.
  final restoring = args.contains(Autostart.argument);
  final requests = [
    if (args.contains('--new')) 'new',
    for (final arg in args)
      if (!arg.startsWith('--')) 'open ${File(arg).absolute.path}',
  ];
  if (requests.isEmpty && !restoring) requests.add('show');
  final instance = await SingleInstance.claim(files.notesDir, requests: requests);
  if (instance == null) exit(0);

  final store = await NoteStore.open(files)..watchFolder();
  final app = NotesAppViewModel(
    store: store,
    platform: WindowPlatform.current(),
    settings: settings,
    autostart: Autostart.locate(),
    quit: () async {
      await instance.close();
      exit(0);
    },
    // The new run must find the socket free, so this one lets go of it first.
    relaunch: () async {
      await instance.close();
      await Process.start(Platform.resolvedExecutable, const [], mode: ProcessStartMode.detached);
      exit(0);
    },
  );
  instance.requests.listen(app.handle);
  runWidget(KlakuNotesApp(viewModel: app, requests: requests));
}
