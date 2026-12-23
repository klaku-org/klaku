import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';

/// Shows a sheet with [builder]'s content, headed by [title], and returns the
/// value it's popped with. For choices like what to add here, or which of a few
/// actions to take.
///
/// With touch, it rises from the bottom of the screen over a scrim, as tall as
/// its content up to most of the screen, then scrolling. Dragging its grab bar
/// down closes it, as do a press on the scrim and Back. With a mouse, the same
/// sheet is a panel positioned at [context]'s widget, like a menu at its
/// anchor: below it, or above if there's no room, and closed by Escape or a
/// press outside.
///
/// [title] heads it in the large, light heading style, one step below a page
/// title, lowercase like other chrome text. [label] names it for screen readers
/// when there's no [title].
///
/// {@category Feedback}
Future<T?> showKSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  String? label,
}) {
  final theme = KlakuTheme.of(context);
  final navigator = Navigator.of(context);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final name = title ?? label ?? '';
  Widget content(BuildContext context) => themes.wrap(Builder(builder: builder));
  if (theme.density.minHitSize > 0) {
    return navigator.push<T>(
      _RisingSheet<T>(
        content: content,
        title: title,
        label: name,
        scrim: theme.scheme.colors.scrim,
        dismiss: KLocalizations.of(context).dismiss,
        duration: KMotion.of(context).slow,
      ),
    );
  }
  final box = context.findRenderObject() as RenderBox?;
  final anchor = box == null || !box.hasSize ? Rect.zero : box.localToGlobal(Offset.zero) & box.size;
  return navigator.push<T>(
    _AnchoredSheet<T>(
      content: content,
      title: title,
      label: name,
      anchor: anchor,
      dismiss: KLocalizations.of(context).dismiss,
      duration: KMotion.of(context).fast,
    ),
  );
}

/// A sheet rising from the bottom of the screen, dragged down to close.
class _RisingSheet<T> extends PopupRoute<T> {
  _RisingSheet({
    required this.content,
    required this.title,
    required this.label,
    required this.scrim,
    required this.dismiss,
    required this.duration,
  });

  final WidgetBuilder content;
  final String? title;
  final String label;
  final Color scrim;
  final String dismiss;
  final Duration duration;

  @override
  Color? get barrierColor => scrim;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => dismiss;

  @override
  Duration get transitionDuration => duration;

  /// The fling velocity that closes the sheet, in pixels per second.
  static const _flung = 700.0;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final media = MediaQuery.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.9 - media.padding.top),
        child: _Sheet(
          title: title,
          label: label,
          rising: true,
          onDragStart: () => navigator?.didStartUserGesture(),
          onDrag: (dy, height) => controller!.value = (controller!.value - dy / math.max(height, 1)).clamp(0, 1),
          onDragEnd: (velocity) {
            navigator?.didStopUserGesture();
            if (velocity > _flung || controller!.value < 0.6) {
              navigator?.pop();
            } else {
              controller!.forward();
            }
          },
          child: Builder(builder: content),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Dragged, it moves by hand: no curve then, so it stays under the finger.
    final byHand = navigator?.userGestureInProgress ?? false;
    final curved = byHand
        ? animation
        : CurvedAnimation(parent: animation, curve: KMotion.enter, reverseCurve: KMotion.exit);
    return SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
      child: child,
    );
  }
}

/// A sheet positioned at what opened it, like a menu, for mouse use.
class _AnchoredSheet<T> extends PopupRoute<T> {
  _AnchoredSheet({
    required this.content,
    required this.title,
    required this.label,
    required this.anchor,
    required this.dismiss,
    required this.duration,
  });

  final WidgetBuilder content;
  final String? title;
  final String label;
  final Rect anchor;
  final String dismiss;
  final Duration duration;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => dismiss;

  @override
  Duration get transitionDuration => duration;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      CustomSingleChildLayout(
        delegate: _ByAnchor(anchor),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: _Sheet(
            title: title,
            label: label,
            rising: false,
            child: Builder(builder: content),
          ),
        ),
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}

/// Positions the sheet below its anchor, or above if there's no room, kept off
/// the edges.
class _ByAnchor extends SingleChildLayoutDelegate {
  _ByAnchor(this.anchor);

  final Rect anchor;

  static const _margin = KSpace.s8;
  static const _gap = KSpace.s4;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest).deflate(const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size child) {
    var y = anchor.bottom + _gap;
    if (y + child.height > size.height - _margin && anchor.top - _gap - child.height >= _margin) {
      y = anchor.top - _gap - child.height;
    }
    return Offset(
      anchor.left.clamp(_margin, math.max(_margin, size.width - _margin - child.width)),
      y.clamp(_margin, math.max(_margin, size.height - _margin - child.height)),
    );
  }

  @override
  bool shouldRelayout(_ByAnchor old) => anchor != old.anchor;
}

/// The sheet panel: raised, with a header, and scrollable content.
class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.title,
    required this.label,
    required this.rising,
    required this.child,
    this.onDragStart,
    this.onDrag,
    this.onDragEnd,
  });

  final String? title;
  final String label;
  final bool rising;
  final Widget child;
  final VoidCallback? onDragStart;
  final void Function(double dy, double height)? onDrag;
  final ValueChanged<double>? onDragEnd;

  @override
  Widget build(BuildContext context) => KTone.raised(fill: false, child: Builder(builder: _panel));

  Widget _panel(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final gutter = KSpace.s16;
    final bottom = rising ? MediaQuery.paddingOf(context).bottom : 0.0;
    final head = <Widget>[
      if (rising) _GrabBar(onClose: () => Navigator.maybePop(context)),
      if (title case final title?)
        Padding(
          padding: EdgeInsets.fromLTRB(gutter, rising ? 0 : gutter, gutter, KSpace.s8),
          child: Semantics(
            header: true,
            child: Text(title, style: theme.typography.heading.copyWith(color: colors.ink)),
          ),
        ),
    ];
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: label,
      child: Container(
        decoration: BoxDecoration(
          color: colors.background,
          border: rising ? Border(top: BorderSide(color: colors.rule)) : Border.all(color: colors.rule),
          borderRadius: const BorderRadius.all(KRadius.overlay),
          boxShadow: theme.shadows.overlay,
        ),
        child: DefaultTextStyle(
          style: theme.typography.body.copyWith(color: colors.ink),
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The head is what is dragged: the content scrolls.
                if (rising)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onVerticalDragStart: (_) => onDragStart?.call(),
                    onVerticalDragUpdate: (d) =>
                        onDrag?.call(d.delta.dy, context.size?.height ?? constraints.maxHeight),
                    onVerticalDragEnd: (d) => onDragEnd?.call(d.velocity.pixelsPerSecond.dy),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: head),
                  )
                else
                  ...head,
                Flexible(
                  child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(0, 0, 0, KSpace.s8 + bottom), child: child),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The grab bar for dragging a rising sheet down. Pressing it also closes the
/// sheet, so screen reader and keyboard users can close it too.
class _GrabBar extends StatelessWidget {
  const _GrabBar({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    return KPressable(
      onPressed: onClose,
      semanticLabel: KLocalizations.of(context).close,
      enlargeHitArea: false,
      builder: (context, states) => KFocusRing(
        visible: states.isFocused,
        child: SizedBox(
          height: KSpace.s24,
          child: Center(
            child: Container(width: KSpace.s32, height: KSpace.s4, color: colors.ruleStrong),
          ),
        ),
      ),
    );
  }
}
