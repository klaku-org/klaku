import 'package:flutter/widgets.dart';
import 'package:klaku_desktop/views.dart';
import 'package:widgetbook/widgetbook.dart';

import 'frame.dart';

/// A screen the desktop fills.
const _screen = Size(1280, 800);

/// Klaku Desktop: windows open, one in use; one filling the desk; one put
/// away in the panel; and the desk with nothing open.
final desktop = WidgetbookFolder(
  name: 'Desktop',
  children: [
    WidgetbookComponent(
      name: 'DesktopView',
      useCases: [
        WidgetbookUseCase(name: 'windows open and one in use', builder: (_) => _desktop(_windows)),
        WidgetbookUseCase(
          name: 'a window filling the desk',
          builder: (_) => _desktop([
            _windows[0],
            _window(2, 'Documents', const Rect.fromLTWH(0, 0, 1280, 760), focused: true, maximized: true),
          ]),
        ),
        WidgetbookUseCase(
          name: 'a window put away',
          builder: (_) => _desktop([
            _windows[0],
            _window(2, 'Documents', const Rect.fromLTWH(128, 96, 720, 512), minimized: true),
            _windows[2],
          ]),
        ),
        WidgetbookUseCase(name: 'nothing open', builder: (_) => _desktop(const [])),
      ],
    ),
  ],
);

final _windows = [
  _window(1, 'Groceries', const Rect.fromLTWH(96, 64, 360, 452)),
  _window(2, 'Documents', const Rect.fromLTWH(128, 96, 720, 512)),
  // A program that draws its own title bar: the desktop draws none.
  _window(3, 'Terminal', const Rect.fromLTWH(560, 200, 640, 400), decorated: false, focused: true),
];

DesktopWindow _window(
  int id,
  String title,
  Rect frame, {
  bool decorated = true,
  bool focused = false,
  bool maximized = false,
  bool minimized = false,
}) => DesktopWindow(
  id: id,
  title: title,
  frame: frame,
  decorated: decorated,
  focused: focused,
  maximized: maximized,
  minimized: minimized,
);

Widget _desktop(List<DesktopWindow> windows) => framed(
  _screen,
  DesktopView(
    state: DesktopState(windows: windows, now: DateTime(2026, 12, 18, 9, 30)),
    onFocus: ignore,
    onClose: ignore,
    onMinimize: ignore,
    onMaximize: ignore,
    onMoveStart: ignore,
    onResizeStart: ignore,
    onPanelPressed: ignore,
  ),
);
