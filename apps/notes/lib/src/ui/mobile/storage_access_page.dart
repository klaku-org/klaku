import 'package:flutter/widgets.dart';

import 'storage_access_view.dart';

/// [StorageAccessView] at work: the way to Android's page for saying yes,
/// and coming back from there, a check again.
class StorageAccessPage extends StatefulWidget {
  const StorageAccessPage({
    required this.notesFolder,
    required this.hasAccess,
    required this.askForAccess,
    required this.onGranted,
    super.key,
  });

  /// Where the notes will go, as the user would find it.
  final String notesFolder;
  final Future<bool> Function() hasAccess;
  final Future<void> Function() askForAccess;
  final VoidCallback onGranted;

  @override
  State<StorageAccessPage> createState() => _StorageAccessPageState();
}

class _StorageAccessPageState extends State<StorageAccessPage> {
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

  /// Before Android 11 the answer comes in a dialog, and is in when the ask
  /// returns; after, it comes on resuming from Settings.
  Future<void> _ask() async {
    await widget.askForAccess();
    await _check();
  }

  Future<void> _check() async {
    if (await widget.hasAccess()) widget.onGranted();
  }

  @override
  Widget build(BuildContext context) => StorageAccessView(notesFolder: widget.notesFolder, onAllow: _ask);
}
