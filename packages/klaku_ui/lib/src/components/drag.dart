import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Something that can be picked up and dropped on a [KDropTarget]: a file
/// onto a folder, a sidebar's place, a step of a trail.
///
/// Under a mouse it is dragged at once; under a finger it is held first,
/// for as long as a tile is ([KMotion.hold]), so a swipe still scrolls.
/// What is dragged is a copy of it, raised over the page; where it was is
/// left faint until it is dropped.
///
/// Dragging is for a pointer. A screen reader and a keyboard move things by
/// a command, a menu's "Move to…", which every app that drags also offers.
class KDraggable<T extends Object> extends StatefulWidget {
  const KDraggable({required this.data, required this.child, this.onDragStarted, this.onDragEnd, super.key});

  /// What a target is given when it is dropped there.
  final T data;
  final Widget child;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnd;

  @override
  State<KDraggable<T>> createState() => _KDraggableState<T>();
}

class _KDraggableState<T extends Object> extends State<KDraggable<T>> {
  final _key = GlobalKey();

  /// Its size when last pressed: the copy is drawn as big.
  Size? _size;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final themes = InheritedTheme.capture(from: context, to: null);
    final directionality = Directionality.of(context);
    // Measured as it is pressed, before the copy is built.
    final child = Listener(
      onPointerDown: (_) => _size = (_key.currentContext?.findRenderObject() as RenderBox?)?.size,
      child: KeyedSubtree(key: _key, child: widget.child),
    );
    // The copy is drawn in the overlay, where neither the theme nor the
    // direction reaches without being brought.
    final feedback = Directionality(
      textDirection: directionality,
      child: themes.wrap(_Lifted(size: _size, child: widget.child)),
    );
    final left = Opacity(opacity: 0.4, child: widget.child);
    void ended(DraggableDetails _) => widget.onDragEnd?.call();
    if (theme.density.minHitSize > 0) {
      return LongPressDraggable<T>(
        data: widget.data,
        delay: KMotion.hold,
        feedback: feedback,
        childWhenDragging: left,
        onDragStarted: widget.onDragStarted,
        onDragEnd: ended,
        child: child,
      );
    }
    return Draggable<T>(
      data: widget.data,
      feedback: feedback,
      childWhenDragging: left,
      onDragStarted: widget.onDragStarted,
      onDragEnd: ended,
      child: child,
    );
  }
}

/// The copy under the pointer: the size it was, raised.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.size, required this.child});

  final Size? size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.9,
      child: DecoratedBox(
        decoration: BoxDecoration(boxShadow: KlakuTheme.of(context).shadows.overlay),
        child: SizedBox(width: size?.width, height: size?.height, child: child),
      ),
    );
  }
}

/// Where a [KDraggable] can be dropped: [child], ringed in the accent and
/// washed with it while something it takes is over it. [onAccept] is given
/// what is dropped; [canAccept], where given, says what it takes, as a
/// folder does not take itself.
class KDropTarget<T extends Object> extends StatelessWidget {
  const KDropTarget({required this.child, required this.onAccept, this.canAccept, super.key});

  final Widget child;
  final ValueChanged<T> onAccept;
  final bool Function(T data)? canAccept;

  @override
  Widget build(BuildContext context) => DragTarget<T>(
        onWillAcceptWithDetails: (details) => canAccept?.call(details.data) ?? true,
        onAcceptWithDetails: (details) => onAccept(details.data),
        builder: (context, candidates, _) {
          if (candidates.isEmpty) return child;
          final colors = KlakuTheme.of(context).colors;
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              color: colors.stateLayer(const {WidgetState.hovered}, on: colors.accent),
              border: Border.all(color: colors.accent, width: KStroke.focus),
              borderRadius: const BorderRadius.all(KRadius.control),
            ),
            child: child,
          );
        },
      );
}
