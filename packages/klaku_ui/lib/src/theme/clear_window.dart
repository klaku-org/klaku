import 'package:flutter/widgets.dart';

/// Marks that the window is transparent wherever nothing is drawn, so the
/// desktop behind shows through. A [KApp] with `seeThrough` enabled places this
/// above its pages, for `KFrosted` surfaces to use.
class ClearWindow extends InheritedWidget {
  const ClearWindow({required super.child, super.key});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ClearWindow>() != null;

  @override
  bool updateShouldNotify(ClearWindow oldWidget) => false;
}
