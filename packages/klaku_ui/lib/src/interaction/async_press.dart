import 'dart:async';

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';

/// A press handler: runs immediately, or returns a future for longer actions
/// like saving or fetching.
///
/// {@category Interaction}
typedef KPressCallback = FutureOr<void> Function();

/// A press that may take a while. While the future [onPressed] returns is
/// running, further presses are ignored, and once it has run for
/// [KMotion.busyDelay], [builder] is told it's busy so it can show that. Quick
/// actions never show a busy state, so nothing flickers. Errors from the future
/// are reported like uncaught errors, and the press becomes available again.
/// While a dialog it opened is showing, it doesn't show as busy: it's waiting
/// on the dialog, which is plainly visible.
///
/// {@category Interaction}
class KAsyncPress extends StatefulWidget {
  const KAsyncPress({required this.onPressed, required this.builder, super.key});

  final KPressCallback? onPressed;

  /// Builds the button, given the press handler (null when disabled) and
  /// whether it's busy.
  final Widget Function(BuildContext context, VoidCallback? onPressed, bool busy) builder;

  @override
  State<KAsyncPress> createState() => _KAsyncPressState();
}

class _KAsyncPressState extends State<KAsyncPress> {
  bool _running = false;
  bool _shown = false;
  Timer? _showing;

  @override
  void dispose() {
    _showing?.cancel();
    super.dispose();
  }

  void _press() {
    if (_running) return;
    final result = widget.onPressed?.call();
    if (result is! Future) return;
    setState(() => _running = true);
    _showing = Timer(KMotion.busyDelay, () {
      if (mounted) setState(() => _shown = true);
    });
    result
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stack) {
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stack,
                library: 'klaku_ui',
                context: ErrorDescription('while what a button started ran'),
              ),
            );
          },
        )
        .whenComplete(() {
          _showing?.cancel();
          if (mounted) {
            setState(() {
              _running = false;
              _shown = false;
            });
          }
        });
  }

  @override
  // Waiting on a dialog it opened, it shows nothing while the dialog is
  // over it: only what still runs once its screen is back on top.
  Widget build(BuildContext context) => widget.builder(
    context,
    widget.onPressed == null ? null : _press,
    _shown && (ModalRoute.isCurrentOf(context) ?? true),
  );
}
