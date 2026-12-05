import 'package:flutter/material.dart';

import '../core/theme.dart';

/// What the app shows until Android lets it keep notes in shared storage:
/// why it asks, and the way to Android's page for saying yes. Coming back
/// from there checks again.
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: panelBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Your notes are files', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(
                'Klaku Notes keeps each note as a text file in ${widget.notesFolder}, where you can '
                'open them in other apps and sync them with your computer, so it needs your '
                'leave to use your storage.',
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(onPressed: _ask, child: const Text('Allow access')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
