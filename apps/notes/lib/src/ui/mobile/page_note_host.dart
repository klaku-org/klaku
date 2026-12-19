import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';

import '../core/note_host.dart';

/// A note shown as a page of its own, filling a phone's screen.
///
/// There is no pointer to hover with and nothing to move, so its commands
/// always show, and the page has no handles. The title is the note's first
/// line, which is already on the page.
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
