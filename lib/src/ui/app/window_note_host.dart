// ignore_for_file: invalid_use_of_internal_member, implementation_imports

import 'package:flutter/src/widgets/_window.dart';
import 'package:flutter/widgets.dart';

import '../../data/services/window_platform.dart';
import '../../domain/note_edge.dart';
import '../core/note_host.dart';

/// A note shown in a desktop window of its own.
class WindowNoteHost implements NoteHost {
  WindowNoteHost(this.window, this.platform);

  final RegularWindowController window;
  final WindowPlatform platform;

  @override
  bool get isActive => window.isActivated;

  @override
  bool get canDrag => platform.frameless;

  @override
  void beginMove(BuildContext context) => platform.beginMove(window);

  @override
  void beginResize(BuildContext context, NoteEdge edge) => platform.beginResize(window, edge);

  @override
  void setTitle(String title) => window.setTitle(title);

  @override
  void addListener(VoidCallback listener) => window.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => window.removeListener(listener);
}
