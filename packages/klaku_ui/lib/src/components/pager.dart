import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../interaction/pressable.dart';

/// A [PageController] that shows a page as the system moves: gliding to it,
/// or at once where motion is reduced.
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

/// Pages side by side, a swipe from one to the next: under [KPivot], and a
/// home's desktop and its apps.
///
/// The pages beside the one shown are built before they are swiped to, and
/// every page is kept once built, out of view or not: a swipe only moves
/// them, so none is built while a finger is on it, and each keeps where it
/// was scrolled to and what was typed in it. Pagers are of few pages; a long
/// run of them, built as they come, is a list.
class KPager extends StatefulWidget {
  const KPager({required this.children, this.controller, this.onChanged, this.semanticIdentifier, super.key});

  final List<Widget> children;

  /// See [KPressable.semanticIdentifier]: on a node an agent scrolls left
  /// or right to move a page, as a swipe does.
  final String? semanticIdentifier;

  /// To show a page from outside; one is made if not given.
  final KPagerController? controller;

  /// Which page is shown, when it changes: as a swipe passes halfway.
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

  /// Shows the page [by] pages on, if there is one.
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
