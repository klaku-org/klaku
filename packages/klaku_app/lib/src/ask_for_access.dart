import 'package:flutter/widgets.dart';

/// Shows [child] once the app has an access it needs to work (such as
/// all-files access), and until then [builder]'s screen asking the system for
/// it.
///
/// Whether the access was [granted] is known before the first frame, so an
/// app that has it never shows the asking screen. Before Android 11, the
/// answer comes from a dialog and is known when [ask] returns. From Android 11
/// on, the person answers in system settings, so access is checked again
/// every time the app resumes.
///
/// {@category Platform}
class AskForAccess extends StatefulWidget {
  const AskForAccess({
    required this.granted,
    required this.hasAccess,
    required this.ask,
    required this.builder,
    required this.child,
    super.key,
  });

  /// Whether the access was granted when the app started.
  final bool granted;

  final Future<bool> Function() hasAccess;
  final Future<void> Function() ask;

  /// Builds the asking screen. The callback it is given requests the access.
  final Widget Function(BuildContext context, VoidCallback onAsk) builder;

  /// What the app shows once it has the access.
  final Widget child;

  @override
  State<AskForAccess> createState() => _AskForAccessState();
}

class _AskForAccessState extends State<AskForAccess> {
  late final AppLifecycleListener _lifecycle;
  late var _granted = widget.granted;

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
    if (_granted || !await widget.hasAccess()) return;
    if (mounted) setState(() => _granted = true);
  }

  @override
  Widget build(BuildContext context) => _granted ? widget.child : widget.builder(context, _ask);
}
