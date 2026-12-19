import 'dart:async';

import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';

/// What a button does when pressed: at once, or, returning a future, over
/// time, as saving or fetching does.
typedef KPressCallback = FutureOr<void> Function();

/// A press that may take a while: while the future [onPressed] returns
/// runs, another press does nothing, and once it has run for
/// [KMotion.busyDelay] [builder] is told it is busy, to show it. A quick
/// one never shows, so nothing flickers. What the future throws is
/// reported, as an uncaught error would be, and the press is free again.
/// While a dialog it opened is over it, it does not show it is busy: what
/// it waits on is the dialog, which is in plain view.
///
/// After `RefreshIndicator`, which holds its indicator until the future
/// its `onRefresh` returns completes.
class KAsyncPress extends StatefulWidget {
  const KAsyncPress({required this.onPressed, required this.builder, super.key});

  final KPressCallback? onPressed;

  /// Builds the button, given what pressing it does (null when it is
  /// disabled) and whether it is busy.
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
