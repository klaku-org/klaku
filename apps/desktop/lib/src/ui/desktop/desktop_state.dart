import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A window as the desktop draws it, in logical pixels.
@immutable
class DesktopWindow {
  const DesktopWindow({
    required this.id,
    required this.title,
    required this.frame,
    this.appId = '',
    this.decorated = true,
    this.focused = false,
    this.maximized = false,
    this.tiled = false,
    this.minimized = false,
    this.live = false,
    Size? buffer,
    Rect? crop,
    this.parts = const [],
  }) : buffer = buffer ?? Size.zero,
       crop = crop ?? Rect.zero;

  /// Height of the title bar the desktop draws over windows that don't draw
  /// their own.
  static const titleHeight = KCaptionButton.titleBarHeight;

  final int id;
  final String title;
  final String appId;

  /// The whole window on the desk: its title bar (if the desktop draws one)
  /// plus its content.
  final Rect frame;

  /// Whether the desktop draws the window's title bar.
  final bool decorated;
  final bool focused;
  final bool maximized;

  /// Whether the window is tiled (filling the desk or half of it), so it can't
  /// be moved or resized by hand.
  final bool tiled;

  /// Hidden, and listed only in the panel.
  final bool minimized;

  /// Whether the content is the program's texture, under [id]. Invented windows
  /// have none.
  final bool live;

  /// The program's buffer size, and the window area within it.
  final Size buffer;
  final Rect crop;

  /// Parts of the window that the program draws on separate surfaces (a
  /// popover, a video), drawn directly above it, bottom to top.
  final List<DesktopSurface> parts;

  DesktopWindow withParts(List<DesktopSurface> parts) => DesktopWindow(
    id: id,
    title: title,
    frame: frame,
    appId: appId,
    decorated: decorated,
    focused: focused,
    maximized: maximized,
    tiled: tiled,
    minimized: minimized,
    live: live,
    buffer: buffer,
    crop: crop,
    parts: parts,
  );

  /// Where the program's window content is: below the title bar, if there is
  /// one.
  Rect get content => decorated ? Rect.fromLTRB(frame.left, frame.top + titleHeight, frame.right, frame.bottom) : frame;

  @override
  bool operator ==(Object other) =>
      other is DesktopWindow &&
      other.id == id &&
      other.title == title &&
      other.appId == appId &&
      other.frame == frame &&
      other.decorated == decorated &&
      other.focused == focused &&
      other.maximized == maximized &&
      other.tiled == tiled &&
      other.minimized == minimized &&
      other.live == live &&
      other.buffer == buffer &&
      other.crop == crop &&
      listEquals(other.parts, parts);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    appId,
    frame,
    decorated,
    focused,
    maximized,
    tiled,
    minimized,
    live,
    buffer,
    crop,
    Object.hashAll(parts),
  );
}

/// A surface placed on the desk, in logical pixels: a menu or tooltip, or part
/// of a window on its own surface.
@immutable
class DesktopSurface {
  const DesktopSurface({
    required this.id,
    required this.rect,
    required this.buffer,
    required this.crop,
    this.live = true,
  });

  final int id;
  final Rect rect;
  final Size buffer;
  final Rect crop;
  final bool live;

  @override
  bool operator ==(Object other) =>
      other is DesktopSurface &&
      other.id == id &&
      other.rect == rect &&
      other.buffer == buffer &&
      other.crop == crop &&
      other.live == live;

  @override
  int get hashCode => Object.hash(id, rect, buffer, crop, live);
}

/// The desktop: its windows bottom to top, the popups above them (with their
/// parts), and the time shown in the panel.
@immutable
class DesktopState {
  const DesktopState({this.windows = const [], this.popups = const [], required this.now});

  /// Bottom to top, including minimized windows, which the panel lists.
  final List<DesktopWindow> windows;
  final List<DesktopSurface> popups;
  final DateTime now;

  @override
  bool operator ==(Object other) =>
      other is DesktopState &&
      listEquals(other.windows, windows) &&
      listEquals(other.popups, popups) &&
      other.now == now;

  @override
  int get hashCode => Object.hash(Object.hashAll(windows), Object.hashAll(popups), now);
}
