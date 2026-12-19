import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';

import '../core/note_host.dart';

/// Hosts a note as a full-screen page on a phone.
///
/// There's no pointer to hover with and nothing to move, so the note's commands
/// are always visible and the page has no handles. There's no separate title
/// either: the note's first line is already on the page.
class PageNoteHost implements NoteHost {
  const PageNoteHost();

  @override
  bool get isActive => true;

  @override
  bool get canDrag => false;

  @override
  void beginMove(BuildContext context) {}

  @override
  void beginResize(BuildContext context, WindowEdge edge) {}

  @override
  void setTitle(String title) {}

  // Nothing about a page changes.
  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
