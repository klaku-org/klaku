import 'package:flutter/foundation.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';

/// The notes a note page reads and edits, wherever they are kept.
///
/// On the desktop that is a folder of text files; in the browser extension it
/// is the extension's storage, reached through its service worker.
abstract class NoteBook extends ChangeNotifier {
  Note? operator [](String id);
  void setText(String id, String text);
  void setColor(String id, NoteColor color);
}
