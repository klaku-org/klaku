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
    this.minimized = false,
    this.live = false,
    Size? buffer,
    Rect? crop,
  })  : buffer = buffer ?? Size.zero,
        crop = crop ?? Rect.zero;

  /// The height of the title bar the desktop draws over a window that does
  /// not draw its own.
  static const titleHeight = KCaptionButton.titleBarHeight;

  final int id;
  final String title;
  final String appId;

  /// The whole window on the desk: its title bar, if the desktop draws one,
  /// and its content.
  final Rect frame;

  /// Whether the desktop draws its title bar.
  final bool decorated;
  final bool focused;
  final bool maximized;

  /// In the panel alone.
  final bool minimized;

  /// Whether its content is the program's texture, under its [id]; an
  /// invented window has none.
  final bool live;

  /// What the program drew, and the window within it.
  final Size buffer;
  final Rect crop;

  /// Where the program's window is, under the title bar if there is one.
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
      other.minimized == minimized &&
      other.live == live &&
      other.buffer == buffer &&
      other.crop == crop;

  @override
  int get hashCode => Object.hash(id, title, appId, frame, decorated, focused, maximized, minimized, live, buffer, crop);
}

/// A menu or a tooltip, placed on the desk, in logical pixels.
@immutable
class DesktopPopup {
  const DesktopPopup({required this.id, required this.rect, required this.buffer, required this.crop, this.live = true});

  final int id;
  final Rect rect;
  final Size buffer;
  final Rect crop;
  final bool live;

  @override
  bool operator ==(Object other) => other is DesktopPopup && other.id == id && other.rect == rect && other.buffer == buffer && other.crop == crop && other.live == live;

  @override
  int get hashCode => Object.hash(id, rect, buffer, crop, live);
}

/// The desktop: its windows bottom to top, the popups over them, and the
/// time in the panel.
@immutable
class DesktopState {
  const DesktopState({this.windows = const [], this.popups = const [], required this.now});

  /// Bottom to top, minimized ones too, which the panel lists.
  final List<DesktopWindow> windows;
  final List<DesktopPopup> popups;
  final DateTime now;

  @override
  bool operator ==(Object other) => other is DesktopState && listEquals(other.windows, windows) && listEquals(other.popups, popups) && other.now == now;

  @override
  int get hashCode => Object.hash(Object.hashAll(windows), Object.hashAll(popups), now);
}
