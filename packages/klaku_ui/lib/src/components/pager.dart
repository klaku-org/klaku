import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';

/// A [PageController] that shows a page as the system expects: animating to it,
/// or jumping when reduced motion is on.
///
/// {@category Layout}
class KPagerController extends PageController {
  KPagerController({super.initialPage});

  /// Goes to [page], once the controller's [KPager] is built.
  void show(int page) {
    if (!hasClients) return;
    final motion = KMotion.of(position.context.storageContext);
    if (motion.slow == Duration.zero) {
      jumpToPage(page);
    } else {
      animateToPage(page, duration: motion.slow, curve: KMotion.enter);
    }
  }
}

/// Pages side by side, one swipe apart: used under [KPivot], and for a home
/// screen's desktop and app list.
///
/// The pages next to the visible one are built before they're swiped to, and
/// every page is kept alive once built, visible or not. A swipe only moves
/// them, so nothing is built mid-swipe, and each page keeps its scroll position
/// and typed text. Pagers hold few pages; a long run of lazily built pages is a
/// list.
///
/// {@category Layout}
class KPager extends StatefulWidget {
  const KPager({required this.children, this.controller, this.onChanged, this.semanticIdentifier, super.key});

  final List<Widget> children;

  /// See [KPressable.semanticIdentifier]. Set on a node that agents scroll left
  /// or right to change pages, as a swipe does.
  final String? semanticIdentifier;

  /// Controls the pager from outside. One is created if not given.
  final KPagerController? controller;

  /// Called when the visible page changes, as a swipe passes halfway.
  final ValueChanged<int>? onChanged;

  @override
  State<KPager> createState() => _KPagerState();
}

class _KPagerState extends State<KPager> {
  KPagerController? _own;
  KPagerController get _controller => widget.controller ?? (_own ??= KPagerController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  /// Shows the page [by] pages away, if there is one.
  void _step(int by) {
    final page = (_controller.page ?? _controller.initialPage).round() + by;
    if (page >= 0 && page < widget.children.length) _controller.show(page);
  }

  @override
  Widget build(BuildContext context) {
    Widget pager = PageView(
      controller: _controller,
      onPageChanged: widget.onChanged,
      // The pages beside the shown one are built before a swipe reaches
      // them, and a screen reader can move to them.
      allowImplicitScrolling: true,
      children: [for (final page in widget.children) _Kept(child: page)],
    );
    if (widget.semanticIdentifier case final id?) {
      // Scrolled left, the next page comes in from the right; mirrored
      // right to left.
      final ltr = Directionality.of(context) == TextDirection.ltr;
      pager = Semantics(
        container: true,
        identifier: id,
        onScrollLeft: () => _step(ltr ? 1 : -1),
        onScrollRight: () => _step(ltr ? -1 : 1),
        child: pager,
      );
    }
    return pager;
  }
}

class _Kept extends StatefulWidget {
  const _Kept({required this.child});

  final Widget child;

  @override
  State<_Kept> createState() => _KeptState();
}

class _KeptState extends State<_Kept> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
