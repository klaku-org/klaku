import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Builds a group's items, each focused through the node [focusNodeFor] returns
/// for its index.
///
/// {@category Interaction}
typedef KRovingBuilder = Widget Function(BuildContext context, FocusNode Function(int index) focusNodeFor);

/// A group of items the keyboard reaches as one control, following WAI-ARIA's
/// radio group and toolbar patterns. Tab stops once, on the [active] item (the
/// selected one, or the first), and the next Tab leaves the group. Arrow keys
/// move through it (mirrored in right-to-left layouts) and wrap; Home and End
/// go to its ends. If [onMove] is given, it's called for each item moved to, so
/// a choice selects as it's reached; otherwise moving only moves focus, and the
/// Tab stop follows it.
///
/// It has no look or semantics of its own; [builder] draws the items, each with
/// the focus node it's given.
///
/// {@category Interaction}
class KRovingGroup extends StatefulWidget {
  const KRovingGroup({required this.length, required this.builder, this.active, this.onMove, super.key});

  final int length;

  /// The selected item, which holds the Tab stop. The first item when null.
  final int? active;

  /// Called with each item moved to by the arrow keys.
  final ValueChanged<int>? onMove;

  final KRovingBuilder builder;

  @override
  State<KRovingGroup> createState() => _KRovingGroupState();
}

class _KRovingGroupState extends State<KRovingGroup> {
  final _nodes = <FocusNode>[];

  /// The Tab stop when nothing is selected: the last focused item.
  int _last = 0;

  int get _stop {
    // Where the focus is, while it is in the group: Tab leaves from there.
    final focused = _nodes.indexWhere((n) => n.hasFocus);
    if (focused >= 0) return focused;
    final active = widget.active;
    if (active != null && active >= 0 && active < widget.length) return active;
    return _last.clamp(0, widget.length - 1 < 0 ? 0 : widget.length - 1);
  }

  void _fit() {
    while (_nodes.length < widget.length) {
      final index = _nodes.length;
      _nodes.add(
        FocusNode(debugLabel: 'KRovingGroup item $index')..addListener(() {
          if (!mounted || index >= _nodes.length) return;
          // The Tab stop follows the focus, and goes back to the chosen one
          // when the focus leaves.
          setState(() {
            if (_nodes[index].hasFocus) _last = index;
          });
        }),
      );
    }
    while (_nodes.length > widget.length) {
      _nodes.removeLast().dispose();
    }
    for (final (i, node) in _nodes.indexed) {
      node.skipTraversal = i != _stop;
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final at = _nodes.indexWhere((n) => n.hasPrimaryFocus);
    if (at < 0 || widget.length == 0) return KeyEventResult.ignored;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final n = widget.length;
    final to = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight => (at + (rtl ? -1 : 1)) % n,
      LogicalKeyboardKey.arrowLeft => (at + (rtl ? 1 : -1)) % n,
      LogicalKeyboardKey.arrowDown => (at + 1) % n,
      LogicalKeyboardKey.arrowUp => (at - 1) % n,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => n - 1,
      _ => null,
    };
    if (to == null) return KeyEventResult.ignored;
    _nodes[to].requestFocus();
    widget.onMove?.call(to);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    _fit();
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _key,
      child: widget.builder(context, (index) => _nodes[index]),
    );
  }
}
