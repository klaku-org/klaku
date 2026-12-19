import 'package:flutter/widgets.dart';

/// A screen that asks the system for an access the app needs to work (such as
/// all-files access). Shows [builder]'s screen until [hasAccess] reports the
/// access granted, then calls [onGranted].
///
/// Before Android 11, the answer comes from a dialog and is known when [ask]
/// returns. From Android 11 on, the user answers in system settings, so access
/// is checked again every time the app resumes.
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

  /// Builds the screen. [onAsk] requests the access.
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
