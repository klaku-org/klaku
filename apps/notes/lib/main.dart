// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart' show AskForAccess;

import 'src/data/repositories/note_store.dart';
import 'src/data/repositories/settings_store.dart';
import 'src/data/services/android_storage.dart';
import 'src/data/services/desktop_entry_autostart.dart';
import 'src/data/services/local_files.dart';
import 'src/data/services/native_environment.dart';
import 'src/data/services/single_instance.dart';
import 'src/ui/app/app.dart';
import 'src/ui/app/app_view_model.dart';
import 'src/ui/core/notes_theme.dart';
import 'src/ui/mobile/mobile_app.dart';
import 'src/ui/mobile/mobile_app_view_model.dart';
import 'src/ui/mobile/storage_access_view.dart';

/// Desktop entry point. `klaku-notes`, or `klaku-notes --new`, starts a new
/// note, and `klaku-notes ~/Desktop/Groceries.md` opens that note, in any
/// folder.
/// If an instance is already running over the same notes folder, the request is
/// forwarded to it.
Future<void> main(List<String> args) async {
  if (Platform.isAndroid) return _runAndroid();

  // The windowing API is gated on a flag the Flutter tool sets only on the
  // master channel. It is a plain framework variable, and nothing in the
  // engine checks it, so a stable SDK can turn it on here.
  isWindowingEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();

  final environment = await desktopEnvironment();
  final settings = await SettingsStore.open(environment.settings);
  final files = environment.notesIn(settings.settings.notesDir);
  // At login (`--restore`) the app asks for nothing: only the notes left open.
  final restoring = args.contains(Autostart.argument);
  final requests = [
    if (args.contains('--new')) 'new',
    for (final arg in args)
      if (!arg.startsWith('--')) 'open ${File(arg).absolute.path}',
  ];
  if (requests.isEmpty && !restoring) requests.add('new');
  final instance = await SingleInstance.claim(Directory(files.folder), requests: requests);
  if (instance == null) exit(0);

  final store = await NoteStore.open(files, adoptOldNames: true)
    ..watchFolder();
  final app = NotesAppViewModel(
    store: store,
    platform: environment.windows,
    settings: settings,
    autostart: environment.autostart,
    folderOf: environment.folderOf,
    warn: stderr.writeln,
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

/// Android entry point: a note to take down, and the settings over it; notes
/// are found and opened in Klaku Files. Notes are files in shared storage,
/// which Android must grant access to first.
Future<void> _runAndroid() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await AndroidStorage.open();
  final settings = await SettingsStore.open(LocalFiles.settings(configDir: storage.config.path));

  MobileAppViewModel? app;
  NoteStore? store;

  // Run again over the notes in the folder the settings name, as at start
  // and after the folder is changed.
  Future<void> run() async {
    app?.dispose();
    store?.dispose();
    final files = LocalFiles.notes(
      chosen: settings.settings.notesDir,
      defaultDir: storage.defaultNotesDir.path,
      stateDir: storage.state.path,
    );
    final opened = store = await NoteStore.open(files, adoptOldNames: true)
      ..watchFolder();
    final running = app = MobileAppViewModel(
      store: opened,
      settings: settings,
      changeNotesFolder: (path) async {
        final folder = await opened.makeFolder(path);
        if (folder == opened.folder) return;
        await settings.setNotesDir(folder);
        await opened.flush();
        await run();
      },
      // The note closed, the app goes, its writes made first.
      leave: () async {
        await opened.flush();
        await SystemNavigator.pop();
      },
    );
    runApp(MobileApp(viewModel: running));
  }

  if (await storage.hasAccess()) return run();
  final shown = storage.defaultNotesDir.path.substring(storage.sharedDir.path.length + 1);
  runApp(
    notesApp(
      AskForAccess(
        hasAccess: storage.hasAccess,
        ask: storage.askForAccess,
        onGranted: run,
        builder: (_, onAsk) => StorageAccessView(notesFolder: shown, onAllow: onAsk),
      ),
    ),
  );
}
