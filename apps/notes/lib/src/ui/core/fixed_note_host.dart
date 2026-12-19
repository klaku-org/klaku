import 'package:flutter/widgets.dart';

import 'package:klaku_window/klaku_window.dart';

import 'note_host.dart';

/// Hosts a note in a place it can't be moved from: a full-screen page on a
/// phone, or a tile another app opened it in, such as Files.
///
/// Shown there, the note is what is being worked on, so its commands are always
/// visible, and it has no handles, since its place moves it. There's no
/// separate title either: the note's first line is already on it.
class FixedNoteHost implements NoteHost {
  const FixedNoteHost();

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
