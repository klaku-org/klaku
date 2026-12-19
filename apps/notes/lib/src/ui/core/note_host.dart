import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';

/// Where a note page is shown, e.g. a desktop window.
///
/// The host has no frame of its own, so the page provides its own handles and
/// asks the host to perform moves.
abstract class NoteHost implements Listenable {
  /// Whether the note has focus, which keeps its commands visible.
  bool get isActive;

  /// Whether the page should provide drag and resize handles at all.
  bool get canDrag;

  /// Starts moving the note with the pointer that just went down.
  void beginMove(BuildContext context);

  /// Starts resizing the note from [edge] with the pointer that just went down.
  void beginResize(BuildContext context, WindowEdge edge);

  /// Sets the note's name where the host can show one, e.g. a window title.
  void setTitle(String title);
}
