// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter/widgets.dart';

import 'src/app.dart';
import 'src/note_store.dart';
import 'src/window_platform.dart';

Future<void> main() async {
  // The windowing API is gated on a flag the Flutter tool sets only on the
  // master channel. It is a plain framework variable, and nothing in the
  // engine checks it, so a stable SDK can turn it on here.
  isWindowingEnabled = true;
  WidgetsFlutterBinding.ensureInitialized();

  final store = await NoteStore.open();
  runWidget(StickyNotesApp(store: store, platform: WindowPlatform.current()));
}
