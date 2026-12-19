import 'package:flutter/foundation.dart';

import '../../domain/note.dart';
import '../../domain/note_color.dart';

/// The notes that a note page reads and edits, regardless of storage. On the
/// desktop, a folder of text files.
abstract class NoteBook extends ChangeNotifier {
  Note? operator [](String id);
  void setText(String id, String text);
  void setColor(String id, NoteColor color);
}
