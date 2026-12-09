import 'package:flutter/widgets.dart';

import '../../data/services/window_platform.dart';
import 'package:klaku_window/klaku_window.dart';
import '../core/note_host.dart';

/// A note shown in a window of its own.
class WindowNoteHost implements NoteHost {
  WindowNoteHost(this.window, {required this.frameless});

  final PlatformWindow window;
  final bool frameless;

  @override
  bool get isActive => window.isActive;

  @override
  bool get canDrag => frameless;

  @override
  void beginMove(BuildContext context) => window.beginMove();

  @override
  void beginResize(BuildContext context, WindowEdge edge) => window.beginResize(edge);

  @override
  void setTitle(String title) => window.setTitle(title);

  @override
  void addListener(VoidCallback listener) => window.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => window.removeListener(listener);
}
