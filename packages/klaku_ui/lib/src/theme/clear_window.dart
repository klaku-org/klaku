import 'package:flutter/widgets.dart';

/// Says the window is clear where nothing is drawn, what is behind it on
/// the desktop showing there: what a [KApp] whose `seeThrough` is on puts
/// over its pages, for a `KFrosted` to let through.
class ClearWindow extends InheritedWidget {
  const ClearWindow({required super.child, super.key});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ClearWindow>() != null;

  @override
  bool updateShouldNotify(ClearWindow oldWidget) => false;
}
