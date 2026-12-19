import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';

/// The source of the desktop's windows and the destination of the shell's
/// decisions about them: the compositor, or invented windows when the shell
/// runs standalone.
///
/// Everything the shell sends is a request. A program may answer a close with a
/// confirmation dialog, or redraw at a different size than requested; the
/// outcome arrives as the next report on [clients], or not at all.
abstract interface class WindowSource {
  ValueListenable<Clients> get clients;

  /// Ids of windows whose program asked to be moved, as a program with its own
  /// title bar does when that bar is dragged. Only the shell knows where
  /// windows are, so it performs the move.
  Stream<int> get moveRequests;

  /// Windows whose program asked to be resized from an edge or corner, as when
  /// a program's own border is dragged.
  Stream<(int, WindowEdge)> get resizeRequests;

  void close(int id);

  /// Asks [id]'s program to redraw at [size], in its own (physical) pixels.
  void resize(int id, Size size);

  /// Tells [id]'s program that it now fills the desk, or no longer does, and
  /// the size to draw at, in its own pixels.
  void maximize(int id, {required bool maximized, required Size size});

  /// Reports where each window's content and each popup is on screen, bottom to
  /// top, in logical pixels, and which window has keyboard focus. The
  /// compositor uses this to find the program under the pointer without asking
  /// the shell each time.
  void showContent(List<(int, Rect)> content, {required int? focused});

  void dispose();
}
