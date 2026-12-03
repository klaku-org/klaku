import 'package:flutter/widgets.dart';

import 'note.dart';
import 'palette.dart';

/// The notes a note page reads and edits, wherever they are kept.
///
/// On the desktop that is a folder of text files; in the browser extension it
/// is the extension's storage, reached through its service worker.
abstract class NoteBook extends ChangeNotifier {
  Note? operator [](String id);
  void setText(String id, String text);
  void setColor(String id, NoteColor color);
}

/// Where a note page is shown: a desktop window, or a frame on a web page.
///
/// Both lack a frame of their own, so the page offers its own handles and
/// asks the host to do the moving.
abstract class NoteHost implements Listenable {
  /// Whether the note has focus, which keeps its commands showing.
  bool get isActive;

  /// Whether the page should offer drag and resize handles at all.
  bool get canDrag;

  /// Starts moving the note with the pointer that just went down.
  void beginMove(BuildContext context);

  /// Starts resizing the note from [edge] with the pointer that just went down.
  void beginResize(BuildContext context, NoteEdge edge);

  /// Names the note where its host can show a name: a window title.
  void setTitle(String title);
}

/// An edge or corner of a note, in the order GTK's `GdkWindowEdge` declares
/// them, so a GTK call can take [index] as it is.
enum NoteEdge { northWest, north, northEast, west, east, southWest, south, southEast }
