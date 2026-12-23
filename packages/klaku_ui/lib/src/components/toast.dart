import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../foundation/grid.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'button.dart';

/// A brief notification of what just happened, at the bottom of the window in
/// the opposite brightness, e.g. `Note deleted`, with an optional [action] to
/// undo it. It dismisses itself after [duration] (longer with an action), and
/// waits while the pointer or focus is on it. Screen readers announce it when
/// it appears.
///
/// Shown with [KToasts.show] (or [showKToast]), one at a time in order, above
/// everything in the app including dialogs, since its layer is above the
/// navigator: menus and popovers above the page, dialogs above those, and
/// toasts above dialogs.
///
/// {@category Feedback}
@immutable
class KToast {
  const KToast({required this.message, this.action, this.onAction, this.duration});

  final String message;

  /// The action's label, lowercase like other chrome text, e.g. `undo`.
  final String? action;
  final VoidCallback? onAction;

  /// How long it shows. Defaults to four seconds, or eight with an action, to
  /// leave time to use it.
  final Duration? duration;

  Duration get shownFor => duration ?? (action == null ? const Duration(seconds: 4) : const Duration(seconds: 8));
}

/// Shows [toast] in [context]'s app.
///
/// {@category Feedback}
void showKToast(BuildContext context, KToast toast) => KToasts.of(context).show(toast);

/// The app's toast host, showing one at a time. [KApp] places it above the
/// navigator.
///
/// {@category Feedback}
class KToasts extends StatefulWidget {
  const KToasts({required this.child, super.key});

  final Widget child;

  static KToastsState of(BuildContext context) {
    final state = context.findAncestorStateOfType<KToastsState>();
    assert(state != null, 'No KToasts above this context: a KApp sets one.');
    return state!;
  }

  @override
  State<KToasts> createState() => KToastsState();
}

/// {@category Feedback}
class KToastsState extends State<KToasts> {
  final _queue = <KToast>[];
  KToast? _showing;
  Timer? _timer;
  Timer? _after;
  bool _held = false;

  /// Queues [toast] after any already showing or queued.
  void show(KToast toast) {
    _queue.add(toast);
    if (_showing == null) _next();
  }

  /// Dismisses the toast that's showing.
  void dismiss() {
    _timer?.cancel();
    setState(() => _showing = null);
    // After it has gone, the next.
    _after?.cancel();
    _after = Timer(KMotion.of(context).standard, () {
      if (mounted && _showing == null) _next();
    });
  }

  void _next() {
    if (_queue.isEmpty) return;
    final toast = _queue.removeAt(0);
    setState(() => _showing = toast);
    final view = View.maybeOf(context);
    if (view != null) SemanticsService.sendAnnouncement(view, toast.message, Directionality.of(context));
    _start(toast);
  }

  void _start(KToast toast) {
    _timer?.cancel();
    _timer = Timer(toast.shownFor, () {
      if (mounted && !_held && identical(_showing, toast)) dismiss();
    });
  }

  void _hold(bool held) {
    if (_held == held) return;
    _held = held;
    // Let go, it has its time again.
    final toast = _showing;
    if (!held && toast != null) _start(toast);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _after?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = KMotion.of(context);
    final toast = _showing;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: AnimatedSwitcher(
              duration: motion.standard,
              switchInCurve: KMotion.enter,
              switchOutCurve: KMotion.exit,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: toast == null
                  ? const SizedBox.shrink()
                  : _Toast(key: ObjectKey(toast), toast: toast, onHold: _hold, onDone: dismiss),
            ),
          ),
        ),
      ],
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.toast, required this.onHold, required this.onDone, super.key});

  final KToast toast;
  final ValueChanged<bool> onHold;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    return Padding(
      padding: EdgeInsets.all(grid.margin),
      child: Align(
        alignment: AlignmentDirectional.bottomStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: MouseRegion(
            onEnter: (_) => onHold(true),
            onExit: (_) => onHold(false),
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onFocusChange: onHold,
              child: KTone.inverse(
                child: Builder(
                  builder: (context) {
                    final theme = KlakuTheme.of(context);
                    return Semantics(
                      container: true,
                      liveRegion: true,
                      identifier: 'toast',
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(KSpace.s16, KSpace.s8, KSpace.s8, KSpace.s8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                toast.message,
                                style: theme.typography.body.copyWith(color: theme.colors.ink),
                              ),
                            ),
                            if (toast.action case final action?) ...[
                              const SizedBox(width: KSpace.s16),
                              KButton(
                                label: action,
                                variant: KButtonVariant.ghost,
                                semanticIdentifier: 'toast.action',
                                onPressed: () {
                                  toast.onAction?.call();
                                  onDone();
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
