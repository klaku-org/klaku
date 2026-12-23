import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';

/// A page transition that fades in while rising slightly, and reverses on exit.
/// [KApp] uses it for every page it pushes.
///
/// {@category App}
class KPageRoute<T> extends PageRoute<T> {
  KPageRoute({required this.builder, super.settings, super.fullscreenDialog});

  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => KMotion.normal.slow;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: builder(context));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (KMotion.of(context).slow == Duration.zero) return child;
    final curved = CurvedAnimation(parent: animation, curve: KMotion.enter, reverseCurve: KMotion.exit);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

/// A [Page] shown as a [KPageRoute], for a [Navigator] given its pages as a
/// list.
///
/// {@category App}
class KRoutePage<T> extends Page<T> {
  const KRoutePage({required this.child, super.key, super.name, super.arguments, super.restorationId});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _PageBasedRoute<T>(this);
}

/// A route built from its page's current state, so a navigator given a new page
/// with the same key shows the new child.
class _PageBasedRoute<T> extends KPageRoute<T> {
  _PageBasedRoute(KRoutePage<T> page) : super(settings: page, builder: _childOf);

  static Widget _childOf(BuildContext context) => (ModalRoute.of(context)!.settings as KRoutePage).child;
}
