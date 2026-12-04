import 'package:flutter/widgets.dart';

import '../../domain/note_edge.dart';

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
