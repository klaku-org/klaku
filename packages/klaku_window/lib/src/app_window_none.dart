import 'app_window.dart';

/// On the web: a page, not a window.
AppWindow appWindow() => const FramedWindow();
