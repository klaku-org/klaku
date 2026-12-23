import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../theme/theme.dart';

/// Something that can be picked up and dropped on a [KDropTarget]: a file onto
/// a folder, a sidebar place or a trail step.
///
/// With a mouse it drags immediately; with touch it must be held first, for as
/// long as a tile ([KMotion.hold]), so a swipe still scrolls. A raised copy
/// follows the pointer, and the original stays faded until dropped.
///
/// Dragging is pointer-only. Screen reader and keyboard users move things with
/// a command instead, such as a menu's Move to…, which every app that supports
/// dragging also provides.
///
/// {@category Interaction}
class KDraggable<T extends Object> extends StatefulWidget {
  const KDraggable({required this.data, required this.child, this.onDragStarted, this.onDragEnd, super.key});

  /// The data a target receives when this is dropped on it.
  final T data;
  final Widget child;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnd;

  @override
  State<KDraggable<T>> createState() => _KDraggableState<T>();
}

class _KDraggableState<T extends Object> extends State<KDraggable<T>> {
  final _key = GlobalKey();

  /// The size when last pressed, so the dragged copy matches it.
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

/// The raised copy under the pointer, at the original size.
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

/// A drop target for [KDraggable]s: [child], outlined and tinted with the
/// accent while an acceptable item is over it. [onAccept] receives the dropped
/// data; [canAccept], if given, filters what it accepts, e.g. a folder can't
/// accept itself.
///
/// {@category Interaction}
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
