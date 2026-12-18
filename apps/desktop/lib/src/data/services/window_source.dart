import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/client.dart';

/// Where the desktop's windows come from, and where what the shell decides
/// about them goes: the compositor, or invented windows when the shell runs
/// on its own.
///
/// What the shell sends is a request. A program may answer a close with a
/// question, or draw at another size than the one asked: the answer is the
/// next report on [clients], or none.
abstract interface class WindowSource {
  ValueListenable<Clients> get clients;

  /// Ids of windows whose program asked to be moved, as a program that
  /// draws its own title bar does when it is dragged: only the shell knows
  /// where windows are, so it carries out the move.
  Stream<int> get moveRequests;

  /// Windows whose program asked to be resized by an edge or corner, as a
  /// program dragging its own edge does.
  Stream<(int, WindowEdge)> get resizeRequests;

  void close(int id);

  /// Asks the program of [id] to draw at [size], in its own pixels.
  void resize(int id, Size size);

  /// Tells the program of [id] it fills the desk, or no longer does, and
  /// the size to draw at, in its own pixels.
  void maximize(int id, {required bool maximized, required Size size});

  /// Where each window's content and each popup is on the screen, bottom to
  /// top, in logical pixels, and which one has the keyboard: the compositor
  /// finds which program a pointer is over from these, without asking the
  /// shell each time.
  void showContent(List<(int, Rect)> content, {required int? focused});

  void dispose();
}
