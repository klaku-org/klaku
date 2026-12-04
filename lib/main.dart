// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/widgets.dart';

import 'src/data/repositories/note_store.dart';
import 'src/data/services/note_files.dart';
import 'src/data/services/window_platform.dart';
import 'src/ui/app/app.dart';
import 'src/ui/app/app_view_model.dart';

Future<void> main() async {
  // The windowing API is gated on a flag the Flutter tool sets only on the
  // master channel. It is a plain framework variable, and nothing in the
  // engine checks it, so a stable SDK can turn it on here.
  isWindowingEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();

  final store = await NoteStore.open(await NoteFiles.locate());
  runWidget(KlakuNotesApp(viewModel: NotesAppViewModel(store: store, platform: WindowPlatform.current())));
}
