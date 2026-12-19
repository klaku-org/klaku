import 'package:flutter/widgets.dart';

/// A screen asking the system for an access the app cannot work without,
/// drawn by [builder] with the way to ask, until [hasAccess] says it is
/// given; then [onGranted].
///
/// Before Android 11 the answer comes in a dialog, and is in when [ask]
/// returns; after, it comes on resuming from Android's settings, so the
/// access is checked again each time the app resumes.
class AskForAccess extends StatefulWidget {
  const AskForAccess({
    required this.hasAccess,
    required this.ask,
    required this.onGranted,
    required this.builder,
    super.key,
  });

  final Future<bool> Function() hasAccess;
  final Future<void> Function() ask;
  final VoidCallback onGranted;

  /// The screen, given what asks.
  final Widget Function(BuildContext context, VoidCallback onAsk) builder;

  @override
  State<AskForAccess> createState() => _AskForAccessState();
}

class _AskForAccessState extends State<AskForAccess> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    await widget.ask();
    await _check();
  }

  Future<void> _check() async {
    if (await widget.hasAccess()) widget.onGranted();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ask);
}
