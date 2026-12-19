import 'package:klaku_notes/notes.dart';

import 'src/web_desktop.dart';

/// The desktop in a web page with Klaku Notes alone, over sample notes, a
/// window each: Notes' demo on its page of klaku.org.
Future<void> main() => runWebDesktop((windows) async {
  windows.run(await sampleNotesApp(windows.platform('org.klaku.Notes')));
});
