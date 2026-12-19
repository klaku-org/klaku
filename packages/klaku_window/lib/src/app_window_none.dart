import 'app_window.dart';

/// On the web there is a page, not a window.
AppWindow appWindow() => const FramedWindow();
